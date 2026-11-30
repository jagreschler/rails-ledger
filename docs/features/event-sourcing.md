# Event-sourced ledger

A second, event-sourced ledger sits beside accounts and entries. The account pages still use the ActiveRecord balance. This one is a log you can replay.

Events are appended to `ledger_events` and are not updated or deleted. A correction is a new event. Each account stream has its own sequence. `AccountBalanceProjection` rebuilds that stream's balance by folding the events. `AccountBalanceCheckpoint` stores the balance and the last sequence it applied. The next read starts from that snapshot and applies only newer events.

A signed-in client can pull the log from `GET /ledger_events`. `after` is a `created_at` timestamp. `event_type` and `stream_type` are optional filters (`account` or `entry`). The list is ordered by `created_at`, then `id`. Replaying the feed rebuilds a replica. A timestamp cursor can skip a later event that shares that timestamp; an id cursor would not.

Main files: `app/models/ledger_event.rb`, `app/models/ledger_snapshot.rb`, `app/event_store/ledger_event_store.rb`, `app/event_store/ledger_event_feed.rb`, `app/projections/account_balance_projection.rb`, `app/snapshots/ledger_snapshot_store.rb`, `app/snapshots/account_balance_checkpoint.rb`, `app/controllers/ledger_events_controller.rb`, `test/models/ledger_event_test.rb`, `test/event_store/ledger_event_store_test.rb`, `test/projections/account_balance_projection_test.rb`, `test/integration/ledger_events_test.rb`.
