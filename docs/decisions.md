# Decisions

## 2026-11-21

Adopted Git flow: `develop` plus release branches, tagged releases on `main` ([Gitflow workflow](https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow)). `main` stays deployable; releases are tested on staging first.

Added `AGENTS.md` and `docs/features/` so coding agents and humans share the same rules.

Manual repo setup: the repo was created public on GitHub for interview demos, and the `develop` branch was created from `main`.

## 2026-11-28

Rails 8.1.4.1 and Ruby 4.0.10, the latest security releases. The app uses stock Rails 8 defaults: SQLite, Solid Queue, Solid Cache, Solid Cable, Hotwire, and the generated Kamal files. One smoke test checks that the home page responds successfully and shows the Rails Ledger heading.

Added the Herb linter for HTML+ERB views and run it in CI with `bin/herb lint`. The `herb` gem is in the development and test group. `.herb.yml` uses Herb's default rules and sets `framework: actionview`. The Herb formatter stays off because it is still experimental.

Sign-in uses the stock Rails 8 authentication generator (`bin/rails generate authentication`): User, Session, Current, the sessions and passwords controllers, the Authentication concern, the passwords mailer, the generated views, and bcrypt. Sign-in is required by default, including the home page. A signed-in user can sign out from the home page.

There is no sign-up page yet. This is a personal ledger, and this change only adds sign-in. A public registration form would let anyone create an account. The first user is created in the Rails console.

## 2026-11-28

Concerns (mixins) are used only for framework-level cross-cutting code like the stock Authentication concern. Domain logic (accounts, entries, balances) uses composition and dependency injection: small plain objects passed in or called directly. Side effects are loosely coupled through events and event handlers (a class publishes a past-tense event; separate handlers do the downstream work). Why: mixins act like multiple inheritance (hidden ancestors, name clashes); composition keeps dependencies explicit and testable.

## 2026-11-28

An account belongs to a user and has a name. An entry belongs to an account and stores a description plus an amount as integer cents, positive or negative. The entry form takes a dollar amount, and the entry converts that to cents before save, so the pages can show dollars without storing floating-point money.

The balance is not stored. It is the sum of that account's entry amounts, computed when the list or the account page is shown. A stored running total would drift if an entry were written without going through that update.

Accounts are loaded through `Current.user`, so a signed-in user only lists, opens, and adds entries on their own accounts. A request for another user's account is not found.

No events or handlers yet. Saving an entry has no side effect beyond the row itself, and the balance is derived from the entries when it is read. Publishing an event with no handler would be an empty abstraction. Events can wait until a later change has a real downstream effect.

## 2026-11-28

Added the arm64-darwin platform to Gemfile.lock so bundle install on Apple Silicon Macs no longer rewrites it. The lockfile previously listed only Linux platforms, so each install on an arm64 Mac appended its own platform entries. Other platforms are unaffected, and Linux machines keep using their own entries.

## 2026-11-29

Chose Tailwind through the `tailwindcss-rails` gem because it is the Rails 8 standard for styling. Installed it with the stock generator, `bin/rails tailwindcss:install`, which adds the Tailwind build, `Procfile.dev`, and `bin/dev`. The sign-in, password, account, and entry pages use those utility classes so text fields are full width and labels, buttons, lists, tables, and flash messages are readable. Why: the app had no CSS, and the email field was too narrow to show a full address. A separate hand-written stylesheet would sit outside the setup Rails already ships.

## 2026-11-29

README is the one place for how to run the app, so nobody has to dig through closed PRs.

## 2026-11-29

Saving an entry on the account page responds with Turbo Streams. The response replaces the balance line, the entries section, and the form. The entries section includes the empty message and the table, so the first entry swaps "No entries yet." for the table. The form is replaced with a blank one.

A normal HTML request still redirects back to the account page. That fallback stays so the save works when the browser does not ask for a Turbo Stream. The validation failure path is unchanged: it re-renders the account page with the errors.

## 2026-11-29

Creating an entry publishes `entry.created` after the row commits. `EntryCreated.subscribe` wires that event to `EventHandlers::EntryCreated::AccountPageRefresh`, which refreshes the balance and the entries list on the account page. The event module is `app/events/entry_created.rb`. The handler is `app/events/event_handlers/entry_created/account_page_refresh.rb`. `app/events` is an autoload root, so `entry_created.rb` maps to `EntryCreated` and `event_handlers/` maps to the `EventHandlers` namespace. `config/initializers/load_domain_event_handlers.rb` calls `subscribe` on every event file in `app/events/` from `to_prepare`, so a reload in development replaces the subscription instead of stacking another one. The entry model does not render or broadcast. This is the first downstream effect of saving an entry, which is why the event exists now: the earlier decision was to wait until a save had a real side effect. The handler is a separate object so the broadcast can change without the model taking on that work.

The account page subscribes with `turbo_stream_from` to that account only. The broadcast reuses the balance partial and the entries partial, and replaces those two elements for every other open tab on the account. The entries helpers take the entries collection that the partial already receives, so the same partial renders during a broadcast, outside a controller, where `@entries` is not set.

The form is not broadcast. The tab that saved the entry already gets a blank form in its Turbo Stream response. Another tab may be halfway through typing an entry, and replacing that form would wipe it.

`config/cable.yml` already matches a stock Rails 8 app. Development uses the async adapter, which delivers to connections in the same process. `bin/dev` runs one web process, so two browser tabs on that server see the update, and the run instructions stay the same. Test uses the test adapter. Production uses Solid Cable, the Rails 8 default, with the cable database. Async does not cross processes, so production keeps Solid Cable. Development stays on async because that is the stock single-process setup and it is enough for local tabs.

## 2026-11-30

The account page refresh broadcasts run in a background job. `EventHandlers::EntryCreated::AccountPageRefresh` enqueues `AccountPageRefreshJob` with the account. Our own job loads entries at run time via `Account#newest_entries` so views only display and callers don't reach into entries. An entry added after enqueue, such as an async import, still shows up because that load happens when the job runs. The job then broadcasts the balance and the entries list. Production already uses Solid Queue, and Solid Queue stores jobs in a local SQLite file, so there is no network trip. A lost live-refresh job is low risk: the tab that saved the entry already has the new balance and list from its Turbo Stream response, and another open tab can reload. Development stays on the default Active Job adapter.

## 2026-11-30

The account balance is cached. The balance is still the sum of that account's entry amounts, and `Account#balance_cents` is still the only public way to read it. Callers and views do not change. Inside, the account reads through `AccountBalanceCache` in `app/caches/account_balance_cache.rb`. That class stores `entries.sum(:amount_cents)` in `Rails.cache` under a per-account key and can expire the key. `app/models` holds only database tables, and service objects live in folders named by function, like `app/caches`. Summing every entry on the account list, the account page, and the live refresh gets slower as the ledger grows, and those three places all read the same balance. Production already uses Solid Cache, the Rails 8 cache store, so this goes through `Rails.cache` and leaves the environment config alone. The test environment stays on the null store. Tests that need a real cache swap in a memory store for that example only.

Expiry is event-driven. Creating an entry already publishes `entry.created` after the row commits, and that is when the balance changes. `EntryCreated.subscribe` in `app/events/entry_created.rb` calls `EventHandlers::EntryCreated::BalanceCacheExpiry`, then `EventHandlers::EntryCreated::AccountPageRefresh`. The expiry handler is `app/events/event_handlers/entry_created/balance_cache_expiry.rb`. Handlers are a single `self.call` that only runs a real class. It only tells `AccountBalanceCache` to expire that account. It does not sum, render, or enqueue. The refresh handler only enqueues `AccountPageRefreshJob`, so the cache is gone before the job renders the balance. The entry model still does not know about the cache. A stored running total on the account would drift if an entry were written without updating it. Dropping the cached sum on `entry.created` keeps the balance derived from the entries.

## 2026-11-30

Added a small event-sourced ledger next to the ActiveRecord accounts and entries, so the two can be compared. The account pages still read the cached sum of entries. Nothing in this change writes those rows, and nothing reads them to build the event stream. The two balances are not kept in sync.

`ledger_events` is an append-only log. A row has a user, a stream id, a stream type, an event type, a JSON payload, and a sequence that starts at 1 inside that user's stream. `LedgerEvent` is read-only once it is saved, so update and destroy raise. A mistake is a new reversing event, such as `account.withdrawn` after `account.deposited`, not an edit. `LedgerEventStore` takes the user, appends the next sequence from `latest_sequence`, and reads that user's stream after a sequence. `AccountBalanceProjection` folds those events into a balance in cents. Snapshots store the same user, so a checkpoint is replayed only for that user.

A snapshot is a checkpoint, not a second source of truth. `AccountBalanceCheckpoint` stores the balance and the sequence of the last event it folded, in `ledger_snapshots`. The next read loads the newest snapshot for that account stream and replays only events with a higher sequence. That balance matches a full replay from the start of the stream. Replaying less history is the point of the snapshot.

`GET /ledger_events` is a signed-in JSON tail of that log, for replication. A consumer can rebuild a replica by replaying the feed. Optional `event_type` and `stream_type` query params limit the pull to one kind of change, for example only `account` streams or only `account.withdrawn`. `after` is a `created_at` timestamp, and the response is ordered by `created_at` then `id`, so events that share a timestamp stay in a stable order in one response. The filter is still `created_at > after`. An event written later with the same timestamp as the cursor is skipped on the next pull. A cursor on `id`, or on the per-stream sequence, would not skip it. The timestamp is there for a simple daily sync; the id is the safer cursor.

`app/models` is only for database-backed ActiveRecord models. `LedgerEvent` and `LedgerSnapshot` stay there. Classes that are not tables live in a folder named for the job, with tests in the matching folder under `test/`: `app/event_store/` (`LedgerEventStore`, `LedgerEventFeed`), `app/projections/` (`AccountBalanceProjection`), and `app/snapshots/` (`LedgerSnapshotStore`, `AccountBalanceCheckpoint`).

The tail feed returns only the signed-in user's events. `bin/rails "ledger:snapshot[USER_ID,STREAM_ID]"` persists a checkpoint for that user and stream, and `bin/rails "ledger:balance[USER_ID,STREAM_ID]"` prints the balance rebuilt from their events. README lists setup, `bin/dev`, tests, lint, those tasks, and the tail feed.

`AccountBalanceCheckpoint#record` was renamed to `persist` at Jason's request.

`LedgerSnapshotStore#record` was renamed to `persist` to match the checkpoint.

## 2026-11-30

The `Ledger` prefix became `Domain` because the log will hold user and account events too. The event row, the snapshot row, the store, the feed, the controller, and `GET /domain_events` use that name. One migration renames both tables, so the indexes and foreign keys follow.

The event store stays hand-built. We skip the Rails Event Store gem for now, so every line stays small and explainable while learning the pattern.

`ledger:snapshot` and `ledger:balance` stay. They checkpoint and print an account balance. A `domain_events:` task name would read as work on the log itself.

Store variables are named `event_store` and `snapshot_store` so each says which store it holds.

## 2026-11-30

A snapshot is also recorded on its own after each append. `DomainEventStore` publishes `domain_event.published` (`DomainEventStore::EVENT_PUBLICATION`). `DomainEventPublication.subscribe` wires that to `EventHandlers::DomainEventPublication::CreateBalanceSnapshot`, whose `call` only invokes `AccountBalanceCheckpoint#persist_if_due`. There is no scheduler. The check runs on the appended event.

`AccountBalanceCheckpoint::SNAPSHOT_BATCH_SIZE` is 500. That is the default count, and a caller can inject a smaller one. `persist_if_due` records when the events since the last snapshot reach that count. The count bounds replay cost per read without snapshotting on every write.

`AccountBalanceCheckpoint::SNAPSHOT_INTERVAL` is 1 hour. It is injected the same way. `persist_if_due` also records when the latest snapshot's `created_at` is at least that old and a newer event exists. The time check keeps quiet streams from going stale between snapshots. It is named SNAPSHOT_INTERVAL because it reads as a duration next to SNAPSHOT_BATCH_SIZE.

The method is now `persist_if_due`, to match `persist`.

The publication on this branch uses the Domain names, `event_store`, and `snapshot_store`. The checkpoint test assigns those stores on separate lines. `ledger:snapshot` calls `AccountBalanceCheckpoint.for_user`.

The snapshot check uses the appended event's own sequence, so each append does one read (the latest snapshot) instead of two. Caching the last snapshot time in Solid Cache was considered and rejected, because Solid Cache is database-backed and would add a stale second copy.

## 2026-11-30

User changes are now domain events, so the `users` table can be rebuilt by replaying a user stream. This is the first step toward rebuilding the whole read model from `domain_events` into an empty database. Account balances were already a fold of events. A person was still a row written directly, so a replay had nothing to rebuild them from.

`Users::CreateUser`, `Users::ChangeUserEmail`, and `Users::ChangeUserPassword` are the commands. Each takes keyword arguments and appends one event: `user.created`, `user.email_changed`, or `user.password_changed`, on `DomainEvent::STREAM_USER`. `user.created` stores `email_address` and `password_digest`. `user.email_changed` stores `email_address`. `user.password_changed` stores `password_digest`. The plain password is hashed with the same `User` password setter the sign-in form uses, and it is not put in the payload.

The users table is a projection. `DomainEventPublication` sends a user-stream event to `EventHandlers::DomainEventPublication::UpdateUserRecord`, which only calls `UserProjection#apply`. That projection inserts the row on `user.created` and updates email or `password_digest` on the later events. Password reset calls `Users::ChangeUserPassword`. There is still no sign-up page. The console command for a first login is `Users::CreateUser.call`.

A command validates the draft `User` before it appends. Email is required, has to match an address shape, and has to be unique after `User` strips and downcases it. `Users::CreateUser` and `Users::ChangeUserPassword` reject a blank password. The failure is `ActiveRecord::RecordInvalid`. No event is written. Password reset rescues that and redirects back to the form. A blank password shows "Password can't be blank". A confirmation that does not match still shows "Passwords did not match."

`UserProjection` saves with `validate: false`. The event is already a checked fact, and the projection only copies it onto the row. When the users row is missing, `apply_created` inserts it with `id` set from `domain_event.user_id`, so a replay into an empty table keeps the id that accounts and events point at.

`user.created` carries `user_id`, like every other event. `Users::CreateUser` inserts the users row through `UserProjection` before appending `user.created`, because every event carries a `user_id` and the foreign key has to be satisfied. The insert and the append run in one transaction. The publication handler applies the same event again, which finds the row and writes the same email and digest, a no-op. That is a trade-off against pure event-first ordering, and it is accepted so the store and the feed keep one rule. `DomainEventStore#events_for` always reads that user's stream. The feed is that user's rows. The migration adds `users.stream_id` for that stream. A person created through `Users::CreateUser` can be removed and signed in again, with the same id, after the saved stream is applied: `user.created`, then the email and password events.

Account publication still checkpoints only `STREAM_ACCOUNT`. A user stream does not write an account snapshot.

The handler was renamed to UpdateUserRecord because the previous name read like a noun, and command/handler classes are verb phrases that say what they do.

## 2026-11-30

`domain_events.user_id` can now be null. A later event may describe the system or the whole company, and that event has no person to point at. The foreign key and the index stay. `DomainEvent` uses `belongs_to :user, optional: true`. `DomainEventStore.new(user: nil)` appends that event, and the row stores a null `user_id`. Events that already belong to a person are unchanged, and the signed-in feed still returns only that person's rows.

## 2026-11-30

`Users::CreateUser` no longer inserts a users row before `user.created`. `user_id` is optional, so the command appends that event with no user. The publication handler calls `UserProjection`, which inserts the row from the event. The signed-in feed returns events whose `user_id` is the current person, and events on that person's own user stream, so `user.created` still shows up. Another person's feed does not include that event.

`user.created` stores the id the users row will get, under `payload["id"]`. `UserProjection` copies that id onto the new row. A replay into an empty table rebuilds the same id, which is the id accounts and other user foreign keys point at. The event's own `user_id` stays null, because the row does not exist yet and the foreign key cannot point at it.

## 2026-11-30

A read replica does not pull events over HTTP. Replicas are our own infrastructure, so they read `domain_events` from the database. `ReplayNewEvents.call(name:)` loads the row in `event_subscriber_positions` for that name, applies each later event in `id` order through `UserProjection`, and stores the new `last_event_id`. A second run with no newer events changes nothing. `bin/rails events:replay_new` runs that command for the `read_replica` position. An id cursor does not skip a later event that shares a timestamp. Kafka could replace the table as the source later. The command would still apply events and store a position. Account balances stay a fold of the account stream on read. This subscriber does not project account events yet.

## 2026-11-30

The per-user JSON feed is gone. `GET /domain_events`, `DomainEventsController`, and `DomainEventFeed` were removed. Replicas read the events table through `ReplayNewEvents`, and nothing else uses the feed.

## 2026-11-30

The subscriber's read model now lives in a second database, `replica`. `ReplayNewEvents` reads `domain_events` on the primary and writes `users` plus `event_subscriber_positions` on the replica, through `ReplicaRecord`. The bookmark belongs only to the replica, so the primary table is dropped. The app's own `users` rows stay on the primary, because sessions and accounts point at them. `bin/rails db:prepare` creates both databases in development, test, and production. Production stores `storage/production_replica.sqlite3` on the same Kamal volume as the primary file. No new secret is required. A later move to Kafka would replace the read of `domain_events`. The replica database would still be the place the projection writes.

## 2026-11-30

Creating an account used to insert the row directly, and there was no rename or close. `Accounts::CreateAccount`, `Accounts::RenameAccount`, and `Accounts::CloseAccount` now append `account.created`, `account.renamed`, and `account.closed` on the account stream. The publication handler calls `AccountProjection`, which copies the event onto the primary accounts row. `ReplayNewEvents` applies that same projection to `ReplicaAccount`, and it applies `UserProjection` to `ReplicaUser`. Each projection ignores events from the other stream, so a user event does not change accounts. The accounts page calls `Accounts::CreateAccount`. Rename and close are commands. There is still no rename or close form.

## 2026-11-30

Account commands now live in `app/commands/accounts/` as `Accounts::CreateAccount`, `Accounts::RenameAccount`, and `Accounts::CloseAccount`. User commands live in `app/commands/users/` as `Users::CreateUser`, `Users::ChangeUserEmail`, and `Users::ChangeUserPassword`. The full class name stays in the file so a search for `CreateAcc` still finds the account command. The folders group commands by the object they change. `ReplayNewEvents` stays in `app/commands/` because it applies every stream, not one object. There is no alias for the old top-level names.

## 2026-11-30

Two accounts can share a name. `account_label` in the accounts helper shows the name with the id in parentheses, such as "Checking (3)", and the account list and account page use that label. The id tells duplicates apart everywhere. The account page also shows `account_created_on`, such as "Created Nov 30, 2026", as human context on that detail page. The list stays the name and id. The name field on the new-account form stays the name alone. Both helpers sit next to `account_balance_in_dollars`.

## 2026-11-30

`bin/rails fake_data:generate` calls `GenerateFakeData`, which creates users and accounts only through `Users::CreateUser` and `Accounts::CreateAccount`. That writes real domain events, so `bin/rails events:replay_new` can copy them onto `storage/development_replica.sqlite3`. The first two accounts for each user are both named Checking, so the name-and-id label has duplicates to tell apart. Entries are skipped because entry events do not exist yet. The task refuses to run in production. `USERS` and `ACCOUNTS` set the counts. The default is 3 users and 2 accounts each. The shared password is `password`.

## 2026-11-30

Do not chain through associations more than one level deep (e.g. user.accounts.order). One occurrence is acceptable; if the same chain appears in more than one place, wrap it in a scope or a method on the model. Views and callers should not reach through associations. That keeps callers from depending on how models are linked (Law of Demeter), and `Account#newest_entries` is the existing example.

## 2026-11-30

`Entries::CreateEntry` appends `entry.created` on its own entry stream. That is the same name as the in-process notification, and both use `DomainEvent::EVENT_ENTRY_CREATED`. The notification still fires from the entry row's `after_create_commit`, after `EntryProjection` inserts the row, so cache expiry and the account page refresh stay on that path. The domain event is the stored log, not a second notification. The accounts page calls `Entries::CreateEntry`. `ReplayNewEvents` applies `EntryProjection` to `ReplicaEntry` and ignores other streams. `GenerateFakeData` now creates two entries on each account through that command.

**Future work: QA database with checkpoints.** Explore a QA environment whose database can be copied from a production snapshot and rolled back to a chosen checkpoint after test changes (for example, testing a third-party import), instead of reloading a full SQL dump each time. Event sourcing makes this practical: every change is a stored event, so state can be rebuilt by replaying history up to a chosen event, the same way the replica database is built today. A checkpoint is just an event position, and a reset means dropping later events and replaying projections to that point. Not built yet; recorded on 2026-11-30.

## 2026-12-01

Renamed `stream_id` to `account_stream_id` in `ledger:snapshot` and `ledger:balance` because both tasks only work on account streams.

`ReplayAllEvents` clears the replica users, accounts, entries, and the named subscriber bookmark, then calls `ReplayNewEvents` so every domain event is applied from the start. That rebuilds a replica that has drifted without copying the projection loop. `events:replay_all` is the thin caller. `VerifyReplication` compares primary users, accounts, and entries to `ReplicaUser`, `ReplicaAccount`, and `ReplicaEntry`: the id and the fields each projection copies. `replication:verify` prints "Replica matches primary" or lists each mismatch and exits non-zero, so a changed replica row is visible before anyone reads from it. Verify is split into `missing_or_changed_on_replica` and `extra_on_replica` so those two checks stay explicit.

`ReplayNewEvents` applies each event and advances `EventSubscriberPosition` in one transaction on the replica database. The projection rows and the bookmark live there together. If a projection raises, that event's replica rows roll back and the bookmark stays on the previous event.

`Accounts::CreateAccount` and `Entries::CreateEntry` no longer pick an id with max+1. Two concurrent creates could compute the same id before either row existed. The database assigns the id when the row is inserted, and that id is still stored on the event so a replay rebuilds the same row. Tests assert behavior (distinct ids, event id matches row), not that max+1 is gone.

`Users::CreateUser` no longer picks an id with max+1. Two concurrent creates could compute the same id before either row existed. The database assigns the id when the row is inserted, and that id is still stored on the event so a replay rebuilds the same row. The command is the only writer of the primary row on create. If the row already exists, the projection's create step leaves it alone. Replaying into an empty table still inserts the row from the event. Tests assert behavior (distinct ids, event id matches row), not that max+1 is gone.

`Accounts::CreateAccount`, `Entries::CreateEntry`, and `Users::CreateUser` each build one record with its stream id and save it, and `save!` raises `RecordInvalid` before any event when the record is invalid.

## 2026-12-02

`VERSION` is the app's semantic version. `1.0.0` is the first release to `main`. Bump that file by hand on the release branch. A pull request into `main` fails unless the new version is higher than `origin/main`, otherwise a release could ship without a bump. A missing `VERSION` on `main` counts as `0.0.0`. The footer shows the version so an interviewer can see which release is running.

**Future work: read-replica routing.** Explore sending read-only customer requests to the event-sourced replica database, served through Kamal, to spread load. Event and session reads stay on the main database. Before that can happen, the replica needs tables that cover every page it would serve, because today it only holds the projection tables. Not built yet; recorded on 2026-11-30.

## 2026-12-02

`GenerateFakeData` writes nine entries on every account through `Entries::CreateEntry`. A short list of paycheck, bill, and purchase amounts is repeated in a loop, with both deposits and withdrawals. The default `bin/rails fake_data:generate` is still 3 users and 2 accounts, so that run records 54 entries. The command stays additive: each email has a random suffix, and a second run adds another batch. `bin/rails db:reset` clears the development databases. `db/seeds.rb` does not load this sample. An entry has no business date, only `created_at`, so the sample does not set dates outside the command. Sample entries are not reversals, so `reversal_of_stream_id` and `reversal_initiated_at` stay empty.

## 2026-12-02

The ledger stays immutable. A mistaken entry is corrected by reversing it, which appends a new entry for the opposite amount on the same account. `Entries::ReverseEntry.call(entry:, user:)` is the command. It appends `entry.reversed` (`DomainEvent::EVENT_ENTRY_REVERSED`) on the reversal's own entry stream. The description is "Reversal of: " plus the original description. The payload keeps the reversal id, description, amount in cents, account id, `reversal_of_stream_id`, and `reversal_initiated_at`, so a replay can rebuild both rows. `reversal_of_stream_id` is the original entry's `stream_id`, a string UUID. That stream id is the entry's identity in the event store and in every read model, and it stays the same when the read model is rebuilt. The read-model id is only the local row number, so the link does not use it.

`EntryProjection` writes `reversal_initiated_at` on the original row and on the reversal row, and writes `reversal_of_stream_id` only on the reversal. It finds the original with `find_by!(stream_id:)`. Those columns are the reversal status on the read model. The entries page reads them from the rows it already loaded. The projection writes them once, when it applies the event, so a later page load is a read of stored columns. Asking again on every request would repeat work the projection already finished, and the answer would live only in the event log until someone folded it.

A reversal cannot be reversed. An entry can be reversed only once. The command locks the entry and reads it again inside the transaction, so a second call is refused even when the caller still holds the row from before the first reverse. A user can reverse only their own entries. The controller only calls the command. `UpdateEntryRecord` only calls the projection.

The entries list groups each reversal with its original in memory, strictly newest first. `Account#grouped_entries` builds a hash of `stream_id` to row id from the entries already loaded, then sorts with `[ -group_id, -entry.id ]`. For a reversal, `group_id` is the original row's id, looked up in that hash by `reversal_of_stream_id`. For every other entry it is the row's own id. Both numbers are negated, and the sort is ascending, so a larger id comes first. The shared group id keeps the pair together, and the negated row id lists the reversal (the higher id) directly above its original. The lookup uses only the loaded rows. It does not query for the partner.

Each entry row shows its `created_at` in `America/New_York` through the `:entry` time format (`l(created_at, format: :entry)`), for example "Dec 2, 2026, 12:19 AM".

Reverse is shown for an entry that has not been reversed and is not itself a reversal. The reversed pair is marked Reversed. The account page lists entries through `grouped_entries`, including the live refresh.

## 2026-12-02

`bin/rails fake_data:generate` accepts optional `EMAIL` and `ENTRIES`. `EMAIL` looks up one existing user and adds the fake accounts and entries to that user, so a developer can sign in as themselves and see the sample. `GenerateFakeData` takes `email_address` and finds that user with one query. If no user has the email, it raises and creates nothing. Without `EMAIL`, the task still creates new users. `ENTRIES` is passed as `entry_count` and sets how many entries each account gets, so a developer can pass 50 or 100. The default is still 9. The constant is `DEFAULT_ENTRY_COUNT`, renamed from `ENTRIES_PER_ACCOUNT` to match `DEFAULT_USER_COUNT` and `DEFAULT_ACCOUNT_COUNT`.

## 2026-12-02

The entries table stripes by group and collapses a reversed pair. A per-row stripe split a reversal from the entry it undoes, and a long list of cancelled pairs was hard to scan. `Account#grouped_entries` returns the groups, and the summary stands in for the original. `choose_entry_group_stripe` alternates the pair's background with the next group. Entries that are not reversed stay normal rows. There is no JavaScript and no new gem.

The summary stands in for the original. Opening a pair shows only the reversal row, so the original description appears once. `Account#grouped_entries` returns those groups itself, a one-entry array or `[ reversal, original ]`, newest group first and the reversal first inside a pair. The helper no longer pairs the rows again. The account page, the create Turbo Stream, and `AccountPageRefreshJob` pass that return value into the entries partial. A reversed pair uses gray text, and both amounts use `line-through`, so the pair reads as cancelled without changing the stripe colors.

## 2026-12-02

The entries table shows a running balance so a person can see how the account total was reached. The top row matches the balance on the page. `Account#running_balances` folds the groups from `grouped_entries` in memory, oldest group first. A reversed pair sums to zero, so the summary line and the reversal row show that same balance. The page already loaded those rows, so the fold does not query.

## 2026-12-02

The add-entry form sits above the entries list. A long list was pushing that form to the bottom of the account page. The table is in a fixed-height box that scrolls on its own, and the header row sticks to the top of the box with a solid background so rows do not show through. The box is the wrapper around the table in the entries partial, so the account page, the create Turbo Stream, and `AccountPageRefreshJob` still replace the same entries target. The form target is unchanged. There is no pagination, no JavaScript, and no new gem.

## 2026-12-02

The entries scroll box reserves scrollbar space so the scrollbar does not clip the last column. The header is its own table above the box, with the same gutter, so the scrollbar starts under the column names and the columns stay aligned.

## 2026-12-02

The shared layout is `max-w-7xl` so the entries table can spread out, and the entry form stays `max-w-3xl` so its fields stay a comfortable width.

## 2026-12-04

Added a scaling section to [Domain events](features/event-sourcing.md): append-only `domain_events`, inline projections, one replica via `events:replay_new` and `events:replay_all`, and `replication:verify`. Further replicas and projection jobs are later.

`image_processing` is now `~> 2.0` (2.2.2, was 1.14.0) because `~> 1.2` stopped below the 2.0.3 fixes for GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc.

Replica sync moved off the request and into Solid Queue. Publishing a domain event calls `EnqueueReplicaSync`, which only enqueues `ReplicaSyncJob`. The job calls `ReplayNewEvents` for `read_replica` after the publishing transaction commits, so the worker sees the new event. `limits_concurrency` allows one `read_replica` sync at a time, and a second job waits, so two workers cannot race the bookmark. The sync still applies only events after the stored id, so a repeated job changes nothing. Primary projections stay inline (`UpdateUserRecord`, `UpdateAccountRecord`, `UpdateEntryRecord`). Pages read the primary, so a rename or close is visible on the redirect. Moving those to jobs would show the previous row. Development uses the same Solid Queue adapter as production. `bin/jobs` runs the worker, and `bin/dev` starts it with the app. The test suite keeps the test queue adapter.

`GET /api/domain_events` lists `domain_events` in id order so a later QA environment can pull production events and replay them. The page size is the constant `Api::DomainEventsController::PAGE_SIZE` (500). The caller cannot change it, so a full page is a closed range of ids and a cached copy never shifts when a new event is appended. A full page uses `expires_in 1.year, public: false, immutable: true`, which sends `Cache-Control: max-age=31556952, private, immutable`, and always names the next page. The short tail and a 401 use `no_store` (`Cache-Control: no-store`). The tail sends `next_page` null, because a newer event can still extend it. `private` is there because the body sits behind a bearer token. A shared gateway cache would need that token in its cache key. Scrubbing is always on, with no switch: `ScrubbedDomainEventSerializer` rewrites `email_address` to a stable `user-<id>@example.com` for that user. The route skips session login. A missing `API_TOKEN` or a wrong bearer token is 401. The token is not stored in the repo. Shared API token auth lives in `ApiTokenAuthentication`, included by `Api::ApiController`, so every API controller gets it. The API namespace defaults to JSON, so API clients get JSON even from Rails error responses.

Real `password_digest` values never leave production. A bcrypt digest can be cracked offline if it leaks. `ScrubbedDomainEventSerializer` replaces the digest instead of dropping it, so a replayed QA user can still sign in with `GenerateFakeData::PASSWORD`. The replacement is the fixed string `ScrubbedDomainEventSerializer::FAKE_PASSWORD_DIGEST`, not a hash made at boot. Bcrypt uses a random salt, so a new digest on every restart would change pages we cache forever. To change the fake password, regenerate that constant and note that cached pages change.

## 2026-12-04

The sign-in page has a Try as guest button. It signs the visitor in as one shared guest so anyone can try the app without signing up. The guest is a normal user with the reserved email `guest@example.com`. `Users::FindOrCreateGuestUser` finds that user, or creates them through `Users::CreateUser` when the email is missing. The first visit appends one `user.created` event, so a fresh database works. A later visit finds the same email and appends nothing. The password is `GenerateFakeData::PASSWORD`, the sample password fake data already uses. Fake-data emails include a random suffix, so they cannot be the stable shared account. The address stays on `example.com`, the same domain as those sample users.

A guest flag column was the other option. It would need a migration, a payload field, and projection changes on the primary and the replica. Email is already unique, so one lookup is enough. There is no Google sign-in. A guest-only reset of sample data is a later change.

## 2026-12-04

A signed-in guest sees Reset fake data. `Users::ResetGuestFakeData` closes that guest's open accounts through `Accounts::CloseAccount`, then calls `GenerateFakeData` for the guest email. Each close appends `account.closed`. The sample appends `account.created` and `entry.created`. The accounts list reads open accounts for every user, so a closed account leaves the page and the new sample is what remains. The rows stay. A second click closes the previous sample and records a new one, so the page stays one fresh set. Another user does not see the button, and `Users::ResetGuestFakeData::Refused` stops their post before any event.

No new event type. Closing already records the end of an account, and the sample commands already build a fresh set. `GenerateFakeData` still refuses to run in production, so the reset does too.

## 2026-12-05

Commands sit in a subfolder named for what they act on. Replication commands are `Replication::ReplayAllEvents`, `Replication::ReplayNewEvents`, and `Replication::VerifyReplication` in `app/commands/replication/`. Sample rows are `FakeData::GenerateFakeData` in `app/commands/fake_data/`. The class line in each file is the full name, same as `Accounts::CreateAccount`. There is no alias for the old top-level names. An earlier note left replay at the top of `app/commands/` because it applies every stream. These folders name the job: copying events onto the replica, or building sample rows. The replay tasks live under `replication:` because every action in this app is an event, so `replication` says more.

The features map is `docs/features.md`. The notes stay in `docs/features/`, one per feature. That file is the only map.

## 2026-12-06

This is the first release from `develop` to `main`. `VERSION` is `0.47.0` because versions follow the last merged pull request, and #47 was the last merge into `develop`. `1.0.0` is kept for the release that includes the production deploy.

The merge into `main` is a regular merge commit, not a squash. A squash would replace the commits from `develop` with one new commit, so `main` would lose those original commits. The merge commit keeps them.

## 2026-12-06

A pull request into `develop` sets `VERSION` to `0.<pull request number>.0`. CI runs `version:check_pull_request` and fails when the file is not that number, so the footer shows the real pull request. Dungeon! builds `major.<pull request>.0` when it tags and leaves `package.json` on a placeholder minor. This app reads `VERSION` for the footer and the tag, so the file has to carry the number in the pull request. Pushing that number from CI after the pull request opened would hide it from review.

Merging into `develop` runs `.github/workflows/tag-version.yml`. It reads the merge commit subject the same way Dungeon! does (a merge commit or a squash subject ending in `(#123)`), tags `v<VERSION>` on that commit, and publishes a GitHub pre-release. `PullRequestMergeCommit` reads the number. `PrereleaseNotes` takes the "What this does and why" section from the pull request body and adds the pull request link. A missing section uses the pull request title. `.github/workflows/release-on-tag.yml` publishes a release for a `v*` tag that does not already have one. The develop workflow creates the pre-release itself, so the tag workflow leaves an existing release alone and does not replace those notes.

Merging a release into `main` tags the same `v<VERSION>` and publishes a full release. The notes are GitHub's generated list of pull requests since the previous full release. That list is the summary to edit by hand with a short paragraph. If the develop pre-release already created the tag, `gh release edit` clears the pre-release flag and replaces the notes instead of failing. `version:check` is unchanged: a pull request into `main` still fails when `VERSION` is not higher than `origin/main`. A missing `VERSION` on `main` counts as `0.0.0`. `PullRequestVersion` is the develop comparison. `VersionBump` is still the main comparison.

A Dependabot pull request, author `dependabot[bot]`, skips the develop check and does not get a tag or a pre-release. The dependency bump ships in the next human pull request's version.

## 2026-12-08

The stock Rails app left two generator files that nothing uses. `app/javascript/controllers/hello_controller.js` writes "Hello World!" when a page sets `data-controller="hello"`. No view does. Stimulus still loads every file in `app/javascript/controllers`, so the controller was registered with no connection. `app/helpers/home_helper.rb` is a module with no methods. No view or test calls it. Rails includes every helper, so the empty module was loaded and did nothing.

`GeneratorStubScan` reads the tree. An empty helper is a file in `app/helpers` whose only code is a module with an empty body. A hello controller is a file named `hello_*.js` under `app/javascript/controllers`, including a nested one. `bin/generator-stubs` prints `Delete the Rails generator stub <file>` for each one and exits non-zero. CI runs that command on every pull request, and `bin/ci` runs it with the other checks. Those two files were the only matches, and they are deleted. A helper that defines a method stays. A Stimulus controller with any other name stays. The features map is unchanged because this is a development check, not a ledger feature.

## 2026-12-10

`websocket-driver` is now 0.9.2 (was 0.9.1). `bin/bundler-audit` failed on 0.9.1 for CVE-2026-144293 and CVE-2026-144294, both high: draft-75/76 buffering can use too much memory, and a client that ignores the Close frame can exhaust memory. The fixes are in 0.9.2. `bundle update websocket-driver --conservative` changed only that gem in Gemfile.lock.

A method chained on a constructor left the object unnamed. The name is the intention. `Account#balance_cents` assigns `balance_cache` and then calls `read`. `EventHandlers::EntryCreated::BalanceCacheExpiry` assigns `balance_cache` and then calls `expire`. `EventHandlers::DomainEventPublication::CreateBalanceSnapshot` assigns `checkpoint` from `AccountBalanceCheckpoint.for_user` and then calls `persist_if_due`. `UpdateAccountRecord`, `UpdateEntryRecord`, and `UpdateUserRecord` assign `projection` and then call `apply`. Tests that built an object and immediately called a method do the same.

`Ledger/NoChainedCall` lives in `lib/rubocop/cop/ledger/no_chained_call.rb` and is required from `.rubocop.yml`. It flags `Const.new(...).method` and `Const.for_*(...).method`. The message names that call, for example `Assign AccountBalanceCache.new(self) to a named local variable before calling .read`. `Const.new(...).call` stays. Commands in this app are `new` and then `call`. ActiveRecord query chains stay, including `where.order`, `where.count`, and `Entry.lock.find`. The app already writes those. Framework calls that are not constructors stay too: `Rails.cache.fetch`, `Current.user`, `Rails.root.join`, `Time.zone.parse`, `PasswordsMailer.reset(user).deliver_later`, `File.basename(...).camelize`, and `ENV["CI"].present?`. `config.autoload_lib` ignores `lib/rubocop`, so boot skips the cop. The features map is unchanged. README mentions the cop next to the other lint commands.

## 2026-12-14

Dependabot pull requests #58, #59, and #60 bumped `puma`, `debug`, and `image_processing` on `main`. Those branches are behind `develop`, so the three bumps were brought onto `develop` together and they ship in the release. `puma` is 8.2.0 (was 8.1.3). `debug` is 1.11.2 (was 1.11.1). `image_processing` is `~> 2.3` (2.3.1, was `~> 2.0` at 2.2.2). `websocket-driver` stays 0.9.2.

## 2026-12-15

`docs/design-patterns.md` is the map of the design patterns this app uses. Each entry says what the pattern is for here and names a real file that follows it. A reader can see which pattern a folder or class follows. The same pull request that adds or moves a pattern updates that file. `docs/features.md` links the map. `VERSION` is `0.65.0` because the highest pull request on the repo was 64.

These docs were corrected to match the code. `Users::CreateUser` saves the users row before appending `user.created`, and `UserProjection` inserts it only when missing. `AGENTS.md` now lists the Solid gems and Hotwire as in use.

`Ledger/NoChainedCall#constructor_call` returns early with `if` and `== false` instead of `unless`. The three checks are still `receiver.call_type?`, `owner.const_type?`, and `factory?(receiver)`. A call that is not a constructor or factory still passes. A constructor or factory chain is still flagged. `Const.new(...).call` still stays. This is the house style from AGENTS.md: write `if` with `== false`, and do not use `unless`.

The collapsed reversed pair repeated the entries table column widths. `accounts/entry_columns` sets them on a colgroup (`w-8`, `w-48`, an automatic column, `w-28`, `w-28`, `w-24`). The summary also set them as a CSS grid, `grid-cols-[2rem_12rem_minmax(0,1fr)_7rem_7rem_6rem]`. Changing one and not the other would make the summary drift from the header. The summary is now a `w-full table-fixed text-left` table that renders `accounts/entry_columns` and one row. The widths live in that column group only. The summary keeps `cursor-pointer`, `list-none`, and a hidden details marker, and it still toggles the pair. The plus, date, description, amount, balance, and Reversed stay in the same cells.

Dependabot now opens pull requests against `develop`. `.github/dependabot.yml` sets `target-branch: develop` on the bundler entry and the github-actions entry. Without that, Dependabot used the default branch, `main`, so its pull requests sat outside Git flow.

The same change brings four open bumps onto `develop`. The RuboCop cache step uses `actions/cache` v6 (was v4). Failed system-test screenshots use `actions/upload-artifact` v7 (was v4). Every job in `.github/workflows/ci.yml` and the checkout in `.github/workflows/tag-version.yml` use `actions/checkout` v7 (was v6). `herb` is 0.11.3 (was 0.11.2). 0.11.3 fixes a cross-site scripting bug in `Herb::Engine`. This app runs herb only as a linter (`bin/herb lint`), so that engine was not in use.

## 2026-12-18

`crass` is now 1.0.10 (was 1.0.8). `bin/bundler-audit` failed on 1.0.8 for GHSA-cpc4-vxpc-8mf7 and GHSA-r354-rvfx-wqvc: `preserve_hacks` incorrectly tokenizes `*` within names, and adjacent tokens serialize incorrectly, both of which can bypass CSS sanitizing. The first advisory is fixed in 1.0.9; the second needs 1.0.10. `bundle update crass --conservative` changed only that gem in Gemfile.lock.

## 2026-12-21

The house style in AGENTS.md already said never use `unless` and never use `!x` negation. That rule lived only in prose, so a later change could put those forms back. `Ledger/NoUnless` and `Ledger/NoBangNegation` live next to `Ledger/NoChainedCall` in `lib/rubocop/cop/ledger/` and are required from `.rubocop.yml`. `Ledger/NoUnless` flags block `unless` and modifier `unless`. The message is `Use if ... == false or a positive if condition instead of unless`. `Ledger/NoBangNegation` flags unary `!`, including `!ready` and `foo.!`. The message is `Use == false, .nil?, .blank?, or a positive check instead of !`. `!=`, `!~`, and bang methods such as `save!` stay. The app already writes `if` with `== false`, `.nil?`, `.blank?`, and `.present?`, so enabling the cops needed no source rewrites. `bin/setup` still has a stock `unless`; RuboCop does not inspect that script. The features map and the design-patterns map are unchanged. README mentions the new cops next to the other lint commands.

## 2026-12-21

Commands already share one shape. Callers use `Something.call(...)`. Each class defines class `call` and instance `call`. Arguments are keywords, or there are none. `test/architecture/command_shape_test.rb` loads every file under `app/commands/` and checks that shape with reflection: instance `call`, class `call`, no `execute`, `run`, or `perform`, and no positional `req` or `opt` parameters on `initialize`, `call`, or `.call`. Nested classes such as `Entries::ReverseEntry::Refused` stay out of the scan because they are not the command. The current commands already follow the shape, so none of them changed. The features map is unchanged. The design-patterns map already describes `Something.call(...)`.

## 2026-12-21

The house rule is to keep files small, up to 150 lines. Five test files were already over that limit: `test/integration/accounts_test.rb` (337), `test/integration/reverse_entry_test.rb` (314), `test/controllers/api/domain_events_controller_test.rb` (197), `test/commands/replication/replay_new_events_test.rb` (187), and `test/commands/fake_data/generate_fake_data_test.rb` (157). `FileSizeScan` reads `*.rb`, `*.erb`, `*.js`, and `*.css` under `app/`, `lib/`, and `test/`. A new test file over 150 lines warns to split it into topic-based categories. A new `app/` or `lib/` file over 150 lines warns that it is getting unwieldy. Those warnings do not fail the build. A grandfathered file may not grow past its baseline count; that growth is an error and fails the build. When a grandfathered file is 150 lines or fewer, or is missing, a warning asks to remove it from `BASELINE`. `bin/file-size-scan` prints warnings, prints errors, and exits non-zero only when errors are present. CI runs that command on every pull request, and `bin/ci` runs it with the other checks. The features map is unchanged because this is a development check, not a ledger feature.

## 2026-12-21

Account, entry, user, and account-balance projections used `if`/`elsif` on `event_type`. Each one now keeps a frozen `HANDLERS` hash from the `DomainEvent::EVENT_*` string to a private method. `HANDLERS.fetch(event_type, :ignore_event)` sends an unknown type to a no-op. Row projections ignore that event. `AccountBalanceProjection` returns the balance unchanged. `self.handled_event_types` returns `HANDLERS.keys`. Apply still returns the same rows and balances. `test/architecture/projection_dispatch_test.rb` loads every file under `app/projections/` and checks that `HANDLERS` is a frozen hash with non-empty string keys, that each handler is a defined method or a callable, and that the file does not branch on `event_type` with `if`, `elsif`, or `case`. The features map is unchanged. The design-patterns projection note names the `HANDLERS` table.

## 2026-12-21

The Nov 30 deposit and withdrawal prototype is gone. No command appended `account.deposited` or `account.withdrawn`. `AccountBalanceProjection` folded only those two types, and `ledger:balance` printed that fold. Pages already read `Account#balance_cents` through `AccountBalanceCache`. The prototype projection, its test, `DomainEvent::EVENT_DEPOSITED`, `DomainEvent::EVENT_WITHDRAWN`, and `ledger:balance` are removed. `AccountBalanceCheckpoint` still records snapshots. It now stores the account's current `balance_cents`. `ledger:snapshot` stays. `test/architecture/events_have_listeners_test.rb` collects every `DomainEvent::EVENT_*` constant, parses `app/commands/` with Prism for published types, and reads each projection's `handled_event_types`. It fails when a constant is unpublished, when a constant has no projection handler, or when a projection handles a type no command publishes. The domain-events note, the design-patterns map, and README drop the prototype balance task.

## 2026-12-21

`action_text-trix` is now 2.1.21 (was 2.1.19). `bin/bundler-audit` failed on 2.1.19 for six Trix advisories, including stored XSS and unsanitized template content. All six are fixed in 2.1.20. `bundle update --conservative action_text-trix` changed only that gem in Gemfile.lock. The bump greens `scan_ruby`.

## 2026-12-21

`bin/rails g command` writes a command and its test in the house shape. `bin/rails g command accounts/archive_account account reason` creates `Accounts::ArchiveAccount` under `app/commands/accounts/` with keyword arguments, plus `test/commands/accounts/archive_account_test.rb`. `bin/rails g command ping` creates `Ping` with no arguments and no `initialize`. The templates have no comments and no TODOs. `config.autoload_lib` ignores `lib/generators`, so Zeitwerk does not load the generator as app code. The design-patterns command note and README name the generator.

## 2026-12-21

`docs/design-patterns.md` names a real file for each pattern. `test/architecture/design_patterns_doc_paths_test.rb` reads the backticked spans in that file and keeps tokens that start with a repo folder such as `app/` or `bin/`, plus root files such as `.rubocop.yml`. A CLI example such as `bin/rails g command accounts/archive_account account` contributes `bin/rails` only. Ruby constants and event names are left out. The test fails when a referenced path is missing and names that path, so the author can update the doc or restore the file. Every path in the current map exists.

## 2026-12-24

The bank CSV import is split into extract, transform, and load in `app/etl`, so reading the file, checking the rows, and writing entries stay separate. `Entries::ImportBankCsv.call(account:, csv:)` runs those three in order and keeps the same call, return value, and `Entries::ImportBankCsv::Refused`. If any row is bad, it imports nothing and raises `Entries::ImportBankCsv::Refused` with every bad row number.

`BankCsvExtractor` reads bank CSV text and returns rows. It does not create entries or touch the database. Ruby 4 does not ship `csv` as a default gem, so the `csv` gem is in the Gemfile. The format is ours: header `Date,Description,Amount`, ISO dates such as `2026-11-15`, and signed dollar amounts such as `-42.50`. Each row has the raw `date`, `description`, and `amount` text, plus `row_number`. The number is the spreadsheet row, with the header as row 1. Blank lines are skipped, including a trailing blank line, and a blank line still takes a row. The sample file is `test/fixtures/files/bank_export.csv`, with made-up rows only. This class was `BankCsvRowsQuery`.

`BankCsvTransformer` turns those raw rows into `occurred_on` as a Date, or nil when the date is missing or invalid, and `amount_cents`. `amount` stays a string because `Entry` already turns that string into cents. Description and amount use `Entry`'s own validations, with one draft entry per row. A bad row has a missing or invalid date, a blank description, or a blank or non-numeric amount. `NaN` and `Infinity` are not a number there, the same as any other bad amount. `problems` lists every bad row as `Row N: ...`.

`BankCsvLoader` adds only the missing entries through `Entries::CreateEntry`. Matching is a count of bank date, description, and `amount_cents` among entries that already have `occurred_on`. A second import of the same file adds nothing. Two identical purchases stay two entries, and no extra column is needed because the count is the match. It locks the account row for the whole load, in one transaction, so two imports at once cannot both add the same rows. Hand-typed entries and reversals have no `occurred_on`, so they never match.

An entry can carry the date its transaction happened at the bank, in optional `occurred_on`. Until now an entry had no business date, only `created_at`, so a later bank import would have shown the day each row was imported. `Entries::CreateEntry` takes optional `occurred_on:`. Existing callers stay the same. The date is stored on the entry and on `entry.created`, so replaying events rebuilds it on the primary and on the replica. Events recorded before this change have no `occurred_on`; they still replay and leave the date empty. The entries table Date column shows `occurred_on` as a date without a time when it is set, and still shows `created_at` with the time when it is not. `entry_date_label` in the entries helper chooses that text for a normal row and for a reversed-pair summary. List order is still newest recorded first. The add-entry form has no date field. A reversal keeps its own `created_at` and does not copy `occurred_on`, because the reversal happened later. `GET /api/domain_events` returns the payload as stored, and scrubbing still rewrites only `email_address` and `password_digest`, so a bank date on an entry event is left as it is.

Dependabot pull requests #71, #72, #73, and #74 bumped `selenium-webdriver`, `thruster`, `bootsnap`, and `debug` on `develop`. Those four bumps are brought onto `develop` together. `selenium-webdriver` is 4.55.0 (was 4.54.0). `thruster` is 0.1.29 (was 0.1.28). `debug` is 1.12.0 (was 1.11.2). `bootsnap` is 1.27.1 (was 1.26.2). Dependabot asked for 1.27.0; 1.27.1 is the smallest release that clears GHSA-g89x-j74c-fw84. The same lockfile update also takes `kamal` to 2.13.0 (was 2.12.0) for GHSA-4php-9m4f-pxp7, `rdoc` to 8.2.0 (was 8.1.0) for GHSA-f2h7-gh53-jh39 and GHSA-r7hm-9qmr-qfh4, and `rubyzip` to 3.9.0 (was 3.7.0) for GHSA-52ff-mjh2-chm5, GHSA-8r6w-687c-6m4x, and GHSA-fmhr-2h97-2qjq. `selenium-webdriver` requires `rubyzip` below 4.0, so 3.9.0 stays on the 3.x line. `bundle update --conservative` changed those gems in Gemfile.lock. Kamal 2.13.0 also records `net-scp` and `net-sftp` as direct dependencies and widens `net-ssh`; those gem versions stay the same.

Rows in this app are rebuilt from `domain_events`, so an import history kept only in a table would be lost on a replay. The event is the record, and the `imports` table is built from `import.created`. The event is named for the import, not the file format, so another source can use it. `imported_at` is in the payload so a replay does not invent a new time from `created_at`. An import that adds nothing is still recorded, with a count of 0, and a refused file is not recorded. The entries and the import are written in one transaction, so an error rolls both back.

Imports are copied to the replica like users, accounts, and entries, so a rebuilt replica has the import history. A replica whose bookmark already passed older `import.created` events needs `replication:replay_all` once, because `replay_new` only reads later events.

Each imported entry keeps the import's `stream_id` as `import_stream_id` on `entry.created`, the same way a reversal keeps `reversal_of_stream_id`. The link is a fact about how the entry was created, so it belongs on that event and needs no second event or extra write. Entries imported before this change stay unlinked.

The account page lists import history between the upload form and the entries. `Account#imports_newest_first` loads that account's imports newest first, by `imported_at` then `id`. The show action, a refused upload, and an invalid entry all pass that list into `imports/history`. An empty list shows "No imports yet." The file name is escaped. The time uses the `:import` format in the app time zone.

The account page can upload a bank CSV. `POST /accounts/:account_id/import` finds the account, reads the file as binary, tags the bytes UTF-8, drops a leading UTF-8 byte order mark, and calls `Entries::ImportBankCsv`. A successful import redirects with a notice from `ImportsHelper`: "5 entries were added.", "1 entry was added.", or "No new entries." A refused file re-renders the account page with 422 and the problems beside the upload form. Those problems are passed to the form as a local and stay out of the flash, because a long list would overflow the session cookie. `CSV.parse` raises `CSV::InvalidEncodingError` for a bad UTF-8 byte in a quoted or an unquoted field, and that error is a `CSV::MalformedCSVError`. A UTF-16 file with a byte order mark is invalid UTF-8 after that read, so CSV raises the same way. `Entries::ImportBankCsv` turns either into `Refused` with "The file is not a valid UTF-8 CSV." A missing file gets "Choose a CSV file." on the same 422 page.

## 2026-12-30

A bank CSV with no `Date,Description,Amount` header was treated as data. A one-row file such as `2026-11-15,Paycheck,1250.00` then imported as a success that added nothing, and a file with the wrong header names listed confusing row problems. `BankCsvExtractor` now requires those three header names, in any order, and raises `BankCsvExtractor::MissingHeader` when they are missing. `Entries::ImportBankCsv` turns that into `Refused` with "The file must start with the header Date,Description,Amount." A header-only file is still a successful import that adds nothing. The extractor test, the import command test, and the upload test fail on the old extractor and pass after this change.

`nokogiri` is now 1.20.0 (was 1.19.7). `bin/bundler-audit` failed on 1.19.7 for GHSA-6hw9-9f4r-6qjx, GHSA-gqcm-cgjr-rj43, and GHSA-m2m9-x8hc-cr69. All three are fixed in 1.19.8. `bundle update --conservative nokogiri` changed only that gem in Gemfile.lock and selected 1.20.0, the current release. The bump greens `scan_ruby`.

## 2026-12-29

An index is a lookup table the database keeps beside a table, so a query such as "entries for this account" can jump to those rows instead of reading every row. The primary `accounts`, `entries`, and `imports` tables already have indexes on `user_id` or `account_id`. The replica copies those same tables, and a later read of one account's replica rows needs the same lookup. The replica create migrations added only the unique `stream_id` indexes, so those lookup indexes were missing. A replica migration now adds `index_accounts_on_user_id`, `index_entries_on_account_id`, and `index_imports_on_account_id`. `test/architecture/replica_indexes_test.rb` compares the live indexes on users, accounts, entries, and imports. It fails when the replica is missing an index the primary has, and the message names the replica migration and `db/replica_schema.rb`. That test fails on the old replica schema and passes after this change.

Imports are copied to the replica, and `Replication::VerifyReplication` already compares them. The domain-events note still left import files off its main-files list, and `replication:verify` plus one README sentence still named only users, accounts, and entries. Those lists now include imports. `test/commands/replication/import_replication_test.rb` already fails when verify misses a changed, missing, or extra replica import, so a second check on the wording was not added.

## 2026-12-30

A 5-row bank CSV import used to queue six `ReplicaSyncJob` runs, one for each stored event. `ReplicaSyncJob` already copies every new event, so one job after the import commits is enough. Account and user events still enqueue a sync when they are stored. A hand-added entry and a reversal enqueue a sync when `entry.created` is published after commit. An import enqueues one sync when `import.created` is published after commit.

`ImportProjection` rebuilds an `imports` row from `import.created`. The history test already rebuilt a deleted row, but it did not sit with the other projection tests, and it did not show that another stream is ignored. `AccountProjection` also had no test file of its own. `test/projections/import_projection_test.rb` applies `import.created` and checks the rebuilt id, account, filename, count, and time, and that a second apply keeps one row. `test/projections/account_projection_test.rb` does the same for create, rename, and close. `test/architecture/projection_test_files_test.rb` fails when a file in `app/projections` has no matching file in `test/projections`, and the message names the missing test file. That check fails on the old tree and passes after these two test files are added.

`import.created` is appended after every imported row has loaded, so it means the import finished. Imported rows go through `Entries::PersistEntry`, which saves the entry and appends `entry.created` without the page-refresh notification. After the import commits, `Imports::CreateImport` publishes `import.created`, which expires the balance cache and queues one `AccountPageRefreshJob`. A hand-added entry and a reversal still publish `entry.created` after commit, so each still queues one refresh.

## 2026-12-31

`DomainEventPublisher` publishes `entry.created` and `import.created` after commit, so `Entries::CreateEntry`, `Entries::ReverseEntry`, and `Imports::CreateImport` no longer instrument those notifications themselves.

## 2027-01-01

`msgpack` is now 1.8.8 (was 1.8.7). `bin/bundler-audit` failed on 1.8.7 for GHSA-9jqc-mfr7-47f3, GHSA-vqmj-5m9p-qq9h, and GHSA-2h8x-wf8h-5gp6. All three are fixed in 1.8.8. `bundle update msgpack --conservative` changed only that gem in Gemfile.lock. The bump greens `scan_ruby`.
