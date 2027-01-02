# Design patterns

Each pattern below is one this app uses. The path is a file that shows it. When a pull request adds or moves a pattern, update this file in that same pull request.

## Command

A command is one action, such as creating an entry, closing an account, or replaying events. Callers use `Something.call(...)`. The class saves the row or appends the domain event. Page refresh and the replica copy are handlers and jobs of their own. `bin/rails g command accounts/archive_account account` writes a namespaced command and its test with keyword arguments.

- `app/commands/entries/create_entry.rb`
- `app/commands/entries/import_bank_csv.rb`
- `app/commands/imports/create_import.rb`
- `app/commands/accounts/close_account.rb`
- `app/commands/users/create_user.rb`
- `app/commands/replication/replay_new_events.rb`
- `app/commands/fake_data/generate_fake_data.rb`

## Query

A query object reads rows for one screen or API page. `DomainEventPageQuery` loads a fixed page of domain events by page number or by an id cursor. The events API controller asks it for that page.

- `app/queries/domain_event_page_query.rb`

## ETL

An import is extract, transform, and load. `BankCsvExtractor` reads CSV text, requires the header `Date,Description,Amount`, and returns the raw date, description, amount, and spreadsheet row number. `BankCsvTransformer` turns those rows into dates and cents, and lists the problems. `BankCsvLoader` writes the missing entries. `Entries::ImportBankCsv` runs the three in that order and loads nothing when there is a problem.

- `app/etl/bank_csv_extractor.rb`
- `app/etl/bank_csv_transformer.rb`
- `app/etl/bank_csv_loader.rb`

## Event store

`DomainEventStore` is the append-only log. A command gives it a stream, an event type, and a payload. The store writes the next sequence for that stream, then publishes `domain_event.published`. The rows are `DomainEvent` records.

- `app/event_store/domain_event_store.rb`
- `app/models/domain_event.rb`

## Domain events and handlers

Publishing uses `ActiveSupport::Notifications`. A handler subscribes and does one downstream job. `DomainEventPublication` updates projections and writes a balance snapshot after a domain event is stored. Account and user events also enqueue the replica sync there. `EntryCreated` expires the balance cache, refreshes the account page, and enqueues the replica sync after a hand-added entry or a reversal commits. `Entries::CreateEntry` and `Entries::ReverseEntry` publish that notification. `Imports::CreateImport` publishes `import.created` after commit. `ImportCreated` expires the cache, refreshes the page, and enqueues one replica sync. `config/initializers/load_domain_event_handlers.rb` calls `subscribe` on each file in `app/events/` whenever the app reloads.

- `app/events/domain_event_publication.rb`
- `app/events/entry_created.rb`
- `app/events/import_created.rb`
- `app/events/event_handlers/domain_event_publication/update_account_record.rb`
- `app/events/event_handlers/domain_event_publication/enqueue_replica_sync.rb`
- `app/events/event_handlers/entry_created/balance_cache_expiry.rb`
- `app/events/event_handlers/entry_created/account_page_refresh.rb`
- `app/events/event_handlers/import_created/balance_cache_expiry.rb`
- `app/events/event_handlers/import_created/account_page_refresh.rb`
- `app/events/event_handlers/entry_created/enqueue_replica_sync.rb`
- `app/events/event_handlers/import_created/enqueue_replica_sync.rb`
- `app/commands/imports/create_import.rb`
- `config/initializers/load_domain_event_handlers.rb`

## Projection

A projection folds events into table rows. Account, entry, and user projections apply later events, such as a rename or an email change, onto the row. Each projection keeps a frozen `HANDLERS` hash from event type to a private method, and an unknown type goes to `ignore_event`. The create commands already save the primary row, so those projections insert a row only when that stream is missing. Passing `record:` points the same class at a replica model, which is how the replica is filled. The replica tables keep the same lookup indexes as the primary tables they copy.

- `app/projections/account_projection.rb`
- `app/projections/entry_projection.rb`
- `app/projections/import_projection.rb`
- `app/projections/user_projection.rb`
- `app/models/replica_account.rb`
- `app/models/replica_import.rb`

## Snapshot

A snapshot stores a balance and the sequence it was folded through, so the next read can resume from there. The event log stays the source of truth. `DomainSnapshotStore` reads and writes those rows. `AccountBalanceCheckpoint` decides when a new checkpoint is due.

- `app/snapshots/domain_snapshot_store.rb`
- `app/snapshots/account_balance_checkpoint.rb`
- `app/models/domain_snapshot.rb`

## Job

Work that should leave the request runs on Solid Queue. `ReplicaSyncJob` copies new domain events onto the replica after the publishing transaction commits, one sync at a time. `AccountPageRefreshJob` broadcasts the balance and the entries list to other open tabs.

- `app/jobs/replica_sync_job.rb`
- `app/jobs/account_page_refresh_job.rb`

## Factory

`AccountBalanceCheckpoint.for_user` builds the event store and the snapshot store for one user, then returns the checkpoint. Callers keep that object in a named local and then call `persist_if_due`.

- `app/snapshots/account_balance_checkpoint.rb`

## Concern

Concerns are for framework filters shared by controllers. `Authentication` requires a signed-in session on `ApplicationController`. `ApiTokenAuthentication` requires the API bearer token on `Api::ApiController`. Domain work stays in commands, projections, and handlers.

- `app/controllers/concerns/authentication.rb`
- `app/controllers/concerns/api_token_authentication.rb`
- `app/controllers/application_controller.rb`
- `app/controllers/api/api_controller.rb`

## Serializer

`ScrubbedDomainEventSerializer` builds the JSON the events API returns. It replaces email addresses, password digests, and bank CSV filenames before that payload leaves the app.

- `app/serializers/scrubbed_domain_event_serializer.rb`

## Cache

`AccountBalanceCache` stores the sum of an account's entry amounts in `Rails.cache` and can drop that key. Pages still read the balance through the account. The `entry.created` handler expires the key.

- `app/caches/account_balance_cache.rb`

## Publisher

`DomainEventPublisher` publishes an in-process notification after the surrounding transactions commit, so listeners hear about a change only once it is saved. `Entries::CreateEntry` uses it to publish `entry.created`.

- `app/publishers/domain_event_publisher.rb`
