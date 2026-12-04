# Domain events

A second, event-sourced log sits beside accounts and entries. The account pages still use the cached ActiveRecord balance. This one is a log you can replay, and each event belongs to one user.

## What event sourcing is
Each change is an event in an append-only log. A read model is the current row or balance, folded from those events in order.

## Benefits for scaling, high load, and throughput
- Append-only writes leave old events unlocked.
- A stored event, or a closed range of a stream, never changes, so an HTTP cache or a CDN can keep that response forever.
- Reads use separate read models and replicas.
- Slow work can run in a background job.
- A new read model is a replay of stored history.

## How rails-ledger uses each benefit
- A saved `DomainEvent` cannot be updated or deleted. A correction is a new event (`entry.reversed`). The request still writes the primary SQLite file.
- Not yet. No route reads events. The planned prod-to-QA events JSON API could serve one event, or a sequence range that stops before the stream head, with long Cache-Control headers.
- Pages read primary rows. `Account#balance_cents` sums entries through `AccountBalanceCache`. `ledger:balance` folds `account.deposited` and `account.withdrawn`; no command appends those. `events:replay_new` copies events after `last_event_id` onto one replica. Pages do not read it. LiteFS or a second subscriber is later.
- `UpdateUserRecord`, `UpdateAccountRecord`, `UpdateEntryRecord`, and `CreateBalanceSnapshot` run in the request. `AccountPageRefreshJob` refreshes the open account page.
- `events:replay_all` rebuilds the replica from the first event (`ReplayAllEvents`).

## Trade-offs
The replica lags until `events:replay_new` or `events:replay_all`. `replication:verify` prints `Replica matches primary` or lists mismatches and exits non-zero.

Events are appended to `domain_events` and are not updated or deleted. A correction is a new event. Each user's account stream has its own sequence. `AccountBalanceProjection` rebuilds that stream's balance by folding the events. `AccountBalanceCheckpoint` stores the balance and the last sequence it applied, for that user. The next read starts from that snapshot and applies only newer events.

Appending an event publishes `domain_event.published`. `EnqueueReplicaSync` enqueues `ReplicaSyncJob` for every published event. The job calls `ReplayNewEvents` for `read_replica` after the transaction commits. The primary record handlers still run in the request. For an account stream, the handler calls `AccountBalanceCheckpoint#persist_if_due`. That records a snapshot when events since the last snapshot reach `SNAPSHOT_BATCH_SIZE` (500), which bounds replay cost per read without snapshotting on every write. It also records when the latest snapshot is at least `SNAPSHOT_INTERVAL` (1 hour) old and a newer event exists, so a quiet stream does not go stale. There is no scheduler. The manual snapshot task still records one on demand. A user stream does not record an account snapshot.

An account stream (`DomainEvent::STREAM_ACCOUNT`) records `account.created`, `account.renamed`, and `account.closed`, plus the balance events `account.deposited` and `account.withdrawn`. The commands are `Accounts::CreateAccount.call(user:, name:)`, `Accounts::RenameAccount.call(account:, name:)`, and `Accounts::CloseAccount.call(account:)`. A blank name is rejected before any event. `account.created` keeps the `id`, `name`, and `user_id` the accounts row will get. `account.renamed` keeps `name`. `account.closed` keeps `closed_at`.

A user stream (`DomainEvent::STREAM_USER`) records `user.created`, `user.email_changed`, and `user.password_changed`. The commands are `Users::CreateUser.call(email_address:, password:)`, `Users::ChangeUserEmail.call(user:, email_address:)`, and `Users::ChangeUserPassword.call(user:, password:)`. Each command checks the draft user first. A missing, malformed, or duplicate email is rejected, and so is a blank password. The failure is `ActiveRecord::RecordInvalid`, and no event is appended. Email is stored the way `User` stores it: stripped and downcased. The plain password is hashed first. The payload keeps `password_digest`. `user.created` also keeps the `id` the users row will get.

`Users::CreateUser` picks a `stream_id` and appends `user.created` with no `user_id`. The publication handler calls `UserProjection`, which inserts the users row from that event and copies `payload["id"]` onto the row. A replay into an empty table rebuilds the same id. Later changes append on the same stream with the person's `user_id`. The projection copies each event onto the row with validation off, because the command already checked it. Password reset calls `Users::ChangeUserPassword`. A blank password stays on the reset form and says the password can't be blank. A mismatch says the passwords did not match.

A replica is a second database. `ReplayNewEvents.call(name:)` reads `domain_events` on the primary and applies each later event in `id` order. `UserProjection` writes `ReplicaUser`. `AccountProjection` writes `ReplicaAccount` for account-stream events and ignores every other stream, including a user event. `EntryProjection` writes `ReplicaEntry`. The command stores `last_event_id` in the replica's `event_subscriber_positions` table. That bookmark table is not on the primary. Running the command again applies nothing new. `ReplicaSyncJob` runs that command for `read_replica` from the Solid Queue worker (`bin/jobs`, also started by `bin/dev`). Only one of those jobs runs at a time. `bin/rails events:replay_new` runs the same command immediately when the worker is not running. In development, `bin/rails db:prepare` creates the primary, replica, and queue databases. Account balances are still rebuilt by `AccountBalanceProjection` when the balance is read.

`bin/rails "ledger:snapshot[USER_ID,ACCOUNT_STREAM_ID]"` persists a snapshot. `bin/rails "ledger:balance[USER_ID,ACCOUNT_STREAM_ID]"` prints the rebuilt balance.

Main files: `app/models/domain_event.rb`, `app/models/domain_snapshot.rb`, `app/event_store/domain_event_store.rb`, `app/projections/account_balance_projection.rb`, `app/projections/account_projection.rb`, `app/projections/user_projection.rb`, `app/commands/accounts/create_account.rb`, `app/commands/accounts/rename_account.rb`, `app/commands/accounts/close_account.rb`, `app/commands/users/create_user.rb`, `app/commands/users/change_user_email.rb`, `app/commands/users/change_user_password.rb`, `app/commands/replay_new_events.rb`, `app/models/replica_record.rb`, `app/models/replica_user.rb`, `app/models/replica_account.rb`, `app/models/event_subscriber_position.rb`, `app/snapshots/domain_snapshot_store.rb`, `app/snapshots/account_balance_checkpoint.rb`, `app/events/domain_event_publication.rb`, `app/events/event_handlers/domain_event_publication/create_balance_snapshot.rb`, `app/events/event_handlers/domain_event_publication/update_account_record.rb`, `app/events/event_handlers/domain_event_publication/enqueue_replica_sync.rb`, `app/events/event_handlers/domain_event_publication/update_user_record.rb`, `app/jobs/replica_sync_job.rb`, `lib/tasks/ledger.rake`, `lib/tasks/events.rake`, `test/models/domain_event_test.rb`, `test/commands/replay_new_events_test.rb`, `test/event_store/domain_event_store_test.rb`, `test/projections/account_balance_projection_test.rb`, `test/projections/user_projection_test.rb`, `test/commands/accounts/account_commands_test.rb`, `test/commands/users/create_user_test.rb`, `test/commands/users/change_user_email_test.rb`, `test/commands/users/change_user_password_test.rb`, `test/snapshots/account_balance_checkpoint_test.rb`, `test/tasks/ledger_rake_test.rb`.
