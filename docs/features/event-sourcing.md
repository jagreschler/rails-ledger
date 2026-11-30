# Domain events

A second, event-sourced log sits beside accounts and entries. The account pages still use the cached ActiveRecord balance. This one is a log you can replay, and each event belongs to one user.

Events are appended to `domain_events` and are not updated or deleted. A correction is a new event. Each user's account stream has its own sequence. `AccountBalanceProjection` rebuilds that stream's balance by folding the events. `AccountBalanceCheckpoint` stores the balance and the last sequence it applied, for that user. The next read starts from that snapshot and applies only newer events.

Appending an event publishes `domain_event.published`. The handler calls `AccountBalanceCheckpoint#persist_if_due`. That records a snapshot when events since the last snapshot reach `SNAPSHOT_BATCH_SIZE` (500), which bounds replay cost per read without snapshotting on every write. It also records when the latest snapshot is at least `SNAPSHOT_INTERVAL` (1 hour) old and a newer event exists, so a quiet stream does not go stale. There is no scheduler. The manual snapshot task still records one on demand.

A signed-in client can pull their own log from `GET /domain_events`. Another user's events are left out. `after` is a `created_at` timestamp. `event_type` and `stream_type` are optional filters. The list is ordered by `created_at`, then `id`. Replaying the feed rebuilds a replica. A timestamp cursor can skip a later event that shares that timestamp; an id cursor would not.

`bin/rails "ledger:snapshot[USER_ID,STREAM_ID]"` persists a snapshot. `bin/rails "ledger:balance[USER_ID,STREAM_ID]"` prints the rebuilt balance.

Main files: `app/models/domain_event.rb`, `app/models/domain_snapshot.rb`, `app/event_store/domain_event_store.rb`, `app/event_store/domain_event_feed.rb`, `app/projections/account_balance_projection.rb`, `app/snapshots/domain_snapshot_store.rb`, `app/snapshots/account_balance_checkpoint.rb`, `app/events/domain_event_publication.rb`, `app/events/event_handlers/domain_event_publication/create_balance_snapshot.rb`, `app/controllers/domain_events_controller.rb`, `lib/tasks/ledger.rake`, `test/models/domain_event_test.rb`, `test/event_store/domain_event_store_test.rb`, `test/projections/account_balance_projection_test.rb`, `test/snapshots/account_balance_checkpoint_test.rb`, `test/integration/domain_events_test.rb`, `test/tasks/ledger_rake_test.rb`.
