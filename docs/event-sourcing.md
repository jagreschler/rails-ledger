# Event sourcing

## What event sourcing is

Event sourcing stores each change as an event: a fact that already happened. The events sit in an append-only log, a list that only grows. A read model is the current answer, such as a user row or a balance, built by folding the log. Folding means walking the events in order and applying each one. The same log can be folded again into that model, or into a new one.

## Benefits for scaling, high load, and throughput

Append-only writes add a row at the end of the log. Writers leave old events alone, so they do not lock those rows to change them. That is what keeps write throughput high when many changes arrive together.

Reads scale out on their own. A request reads a read model, or a replica (an extra copy of those models), built from the events. More readers can be added without sending every read to the writer.

Slow work can move off the request. A projection is the code that folds one event onto a read model. That projection, or another side effect, can run in a background job. The request appends the event and returns.

A new read model can be added at any time. A new question is a new projection over history that is already stored. Replaying that history fills the model in.

## How rails-ledger uses each benefit

**Append-only writes, today.** `DomainEventStore#append` inserts one row in `domain_events`. A saved `DomainEvent` is read-only: update and destroy raise `ActiveRecord::ReadOnlyRecord`. A correction is a new event. `Entries::ReverseEntry` appends `entry.reversed` on a new entry stream. Each stream (a user, an account, or an entry) takes the next `sequence` after `latest_sequence`.

The primary database is one SQLite file, so writers still take turns on that file. `Users::CreateUser`, `Accounts::CreateAccount`, and `Entries::CreateEntry` insert the primary row in the same transaction, then append the event. The publication handler runs and, finding that row, leaves it. `Accounts::RenameAccount`, `Accounts::CloseAccount`, `Users::ChangeUserEmail`, and `Users::ChangeUserPassword` append the event, and the projection updates the primary row before the request finishes. The log only grows. A separate high-throughput append store is later work.

**Reads, today and later.** Pages read the primary `users`, `accounts`, and `entries` rows. The balance on an account page is `Account#balance_cents`, the cached sum of that account's entry amounts in `AccountBalanceCache`. `AccountBalanceProjection` folds `account.deposited` and `account.withdrawn` on an account stream, and `ledger:balance` prints that fold. No command appends those two event types. The page uses the entry sum. `ledger:balance` prints the fold. `AccountBalanceCheckpoint` stores the folded balance and the last sequence in `domain_snapshots`, and the next fold replays only newer events. `ledger:snapshot` records one on demand. After an account-stream append, `EventHandlers::DomainEventPublication::CreateBalanceSnapshot` calls `AccountBalanceCheckpoint#persist_if_due`. That records a snapshot when `SNAPSHOT_BATCH_SIZE` (500) events have arrived since the last one, or when the last snapshot is at least `SNAPSHOT_INTERVAL` (1 hour) old and a newer event exists.

The replica is a second SQLite database. `ReplayNewEvents` reads primary events whose `id` is greater than `EventSubscriberPosition#last_event_id` and applies `UserProjection`, `AccountProjection`, and `EntryProjection` to `ReplicaUser`, `ReplicaAccount`, and `ReplicaEntry`. `events:replay_new` runs that for the position named `read_replica`. That is an events-after-N sync, and it exists for this one replica. Pages still read the primary. In production the replica file sits on the same Kamal volume as the primary. Sending page reads to the replica is later work. A further replica could be another SQLite copy kept current by LiteFS, which this repo does not configure, or a second subscriber that applies events after its own last id.

**Slow work, today and later.** The primary projections run in the request. `DomainEventStore` publishes `domain_event.published`. `DomainEventPublication` calls `EventHandlers::DomainEventPublication::UpdateUserRecord`, `UpdateAccountRecord`, and `UpdateEntryRecord`, and on an account stream also `CreateBalanceSnapshot`. Each handler calls the projection or the checkpoint directly. Moving those projections into background jobs is later work.

One side effect already leaves the request. After the entry row commits, the entry publishes `entry.created`. `EventHandlers::EntryCreated::AccountPageRefresh` enqueues `AccountPageRefreshJob`, which refreshes the open account page. The job does not fold the log. Production runs jobs on Solid Queue. Copying events onto the replica is also outside the request, and it happens when `events:replay_new` is run. That task is not a job.

**New read models, today.** `events:replay_all` calls `ReplayAllEvents` with the name `read_replica`. That deletes the replica users, accounts, and entries, removes that bookmark, and calls `ReplayNewEvents`, so every domain event is applied from the start. A new read model is the same kind of step: a new projection, then a replay of history. The projections in the app today are the user, account, and entry projections, plus the account-balance fold.

## Trade-offs

The replica is eventually consistent. It lags the primary until `events:replay_new` or `events:replay_all` has applied the new events. `replication:verify` runs `VerifyReplication`. It prints `Replica matches primary` when each user, account, and entry id and the projected fields match. Otherwise it lists each mismatch and exits non-zero.

There are more moving parts than a single table write: the commands, `DomainEventStore`, the publication handlers, the projections, the replica database, the subscriber bookmark, and the replay and verify tasks.
