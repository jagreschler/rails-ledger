# rails-ledger

Sample ledger app using Ruby on Rails

## Setup and server

Install gems and prepare the databases. Add `--skip-server` to stop before the server starts.

```sh
bin/setup
```

`bin/setup` runs `bin/rails db:prepare`. That creates the primary database, the replica database, and the Solid Queue database.

In development the primary file is `storage/development.sqlite3`. It holds `domain_events` and the app's own `users` rows. The replica file is `storage/development_replica.sqlite3`. `Replication::ReplayNewEvents` writes users, accounts, entries, imports, and `event_subscriber_positions` there. The queue file is `storage/development_queue.sqlite3`.

In production those files are `storage/production.sqlite3`, `storage/production_replica.sqlite3`, and `storage/production_queue.sqlite3`. Kamal mounts `storage/` as a volume, and the container entrypoint runs `db:prepare`, so those files are created on that volume. No extra secret is required.

Run the app locally. `bin/dev` starts Rails, the Tailwind watcher, and the Solid Queue worker, so CSS reloads on its own and background jobs run. Open http://localhost:3000.

```sh
bin/dev
```

The worker is `bin/jobs`. Use that when the web server is already running and you only need jobs. Publishing a domain event enqueues `ReplicaSyncJob`, except `entry.created`, which enqueues that job from the hand-added entry notification. The worker copies new events onto the replica. The primary users, accounts, entries, and imports are still updated in the request.

There is no sign-up page. On the sign-in page, Try as guest signs you in as one shared guest. The first click creates that user. A later click finds the same user. `Users::FindOrCreateGuestUser.call` does the lookup, and when the email is missing it calls `Users::CreateUser` with `guest@example.com` and `FakeData::GenerateFakeData::PASSWORD` (`password`). There is no Google sign-in.

When that guest is signed in, Reset fake data puts their ledger back to a fresh sample. `Users::ResetGuestFakeData.call(user:)` closes each open account with `Accounts::CloseAccount`, then `FakeData::GenerateFakeData` adds the default accounts and entries for that email. Closed accounts stay stored and drop off the accounts list. A post from anyone else is refused. `FakeData::GenerateFakeData` still refuses to run in production, so this reset does too.

Create a personal login in the console:

```sh
bin/rails console
```

```ruby
Users::CreateUser.call(email_address: "you@example.com", password: "your-password")
```

That saves the users row and records a `user.created` event. The replica's users table is updated from the event. Change an email or password the same way, with `Users::ChangeUserEmail.call(user:, email_address:)` and `Users::ChangeUserPassword.call(user:, password:)`.

Create, rename, or close an account with `Accounts::CreateAccount.call(user:, name:)`, `Accounts::RenameAccount.call(account:, name:)`, and `Accounts::CloseAccount.call(account:)`. Each one appends an account event. The accounts page uses `Accounts::CreateAccount`.

Record an entry with `Entries::CreateEntry.call(account:, description:, amount:)`. Pass optional `occurred_on:` when the bank date is known. Reverse one with `Entries::ReverseEntry.call(entry:, user:)`. Reversing appends `entry.reversed` and adds a new entry for the opposite amount on the same account. The description is "Reversal of: " plus the original description. A reversal cannot be reversed, an entry can be reversed only once, and a user can reverse only their own entries.

Import a bank CSV with `Entries::ImportBankCsv.call(account:, csv:, filename:)`. The text has a header `Date,Description,Amount`, ISO dates, and signed dollar amounts. A file without that header is refused. A second call with the same text adds nothing. A bad row adds nothing and raises `Entries::ImportBankCsv::Refused`. Each successful call records an import, including one that adds nothing. On the account page, pick a `.csv` file and press Import CSV to do the same thing.

Simulate local data without clicking through the app. `FakeData::GenerateFakeData` creates users with `Users::CreateUser`, accounts with `Accounts::CreateAccount`, and entries with `Entries::CreateEntry`, so the events are real. It refuses to run in production. The password for every fake user is `password`. The first two accounts for each user are both named Checking, so the list can show "Checking (id)" twice.

Each account gets nine entries by default. A short list of deposits and withdrawals is repeated until that count is filled. The default run is 3 users and 2 accounts, which is 54 entries. Those entries are not reversals, so `reversal_of_stream_id` and `reversal_initiated_at` stay empty. Fake data does not set `occurred_on`. The Date column then shows `created_at`, the time the command recorded the entry.

The task adds a new batch every time. Emails include a random suffix, so a second run does not replace the first. To clear the development databases and start over, run `bin/rails db:reset`, then generate again. `db/seeds.rb` does not create this sample.

```sh
bin/rails fake_data:generate
```

`USERS`, `ACCOUNTS`, and `ENTRIES` are optional. The defaults are 3 users, 2 accounts each, and 9 entries on every account. `ENTRIES=50` or `ENTRIES=100` puts that many entries on each account.

`EMAIL` adds the accounts and entries to an existing user instead of creating new users, so you can sign in as yourself and see the sample. The user must already exist. Without `EMAIL`, the task still creates new users.

```sh
bin/rails fake_data:generate USERS=3 ACCOUNTS=2 ENTRIES=9
bin/rails fake_data:generate EMAIL=you@example.com ENTRIES=50
```

Then look at `storage/development_replica.sqlite3`. With `bin/dev` or `bin/jobs` running, `ReplicaSyncJob` copies the new users, accounts, entries, and imports onto that replica. `bin/rails replication:replay_new` does the same copy immediately when the worker is not running.

## Commands

`bin/rails g command accounts/archive_account account reason` writes `app/commands/accounts/archive_account.rb` and `test/commands/accounts/archive_account_test.rb`. Extra names become keyword arguments on `self.call`, `initialize`, and `new`. `bin/rails g command ping` writes a command with no arguments.

## Tests and lint

```sh
bin/rails test
bin/rubocop
bin/herb lint
bin/generator-stubs
bin/file-size-scan
bin/rails zeitwerk:check
bin/ci
```

`bin/generator-stubs` fails when an empty helper module or a `hello_*` Stimulus controller is still in the app. The failure line names the file to delete. `bin/file-size-scan` warns when a code file under `app/`, `lib/`, or `test/` is over 150 lines, and it fails only when a grandfathered file grows past its baseline. A grandfathered file that shrinks to 150 lines or fewer, or goes missing, prints a reminder to remove it from the baseline. `bin/ci` also runs the gem audit, the importmap audit, and Brakeman.

`bin/rubocop` includes `Ledger/NoChainedCall`. Call the next method on a named local after `Something.new(...)` or a `Something.for_*` factory. `SomeCommand.new(...).call` stays, which is how commands in this app are built.

`Ledger/NoUnless` flags `unless` in block and modifier form. Write `if` with `== false` or a positive condition. `Ledger/NoBangNegation` flags unary `!`. Write `== false`, `.nil?`, `.blank?`, or a positive check. `!=`, `!~`, and bang methods such as `save!` stay.

## Version

The version is the `VERSION` file at the repo root. The footer shows it on every page.

A pull request into `develop` sets `VERSION` to `0.<pull request number>.0`, for example `0.54.0` for pull request 54. CI fails that pull request when the file does not match. The number is in the file, so the footer, the tag, and the pull request are the same version. A Dependabot pull request (`dependabot[bot]`) skips that check. Merging it does not publish a tag or a pre-release. The dependency bump ships in the next human pull request's version.

Merging into `develop` tags `v<VERSION>` and publishes a GitHub pre-release. The notes are that pull request's "What this does and why" section, then a link to the pull request. If the section is missing, the notes are the pull request title and the link.

A release pull request merges `develop` into `main`. CI still fails that pull request when `VERSION` is not higher than `origin/main`. A missing `VERSION` on `main` counts as `0.0.0`. Merging into `main` tags `v<VERSION>` and publishes a full GitHub release. The notes are GitHub's generated list of pull requests since the previous full release. If the develop pre-release already created that tag, the workflow marks the release as a full release and replaces the notes.

```sh
bin/rails version:check
PULL_REQUEST_NUMBER=54 bin/rails version:check_pull_request
```

`version:check` compares `VERSION` with `origin/main`. `version:check_pull_request` compares it with `0.<PULL_REQUEST_NUMBER>.0`. The tag workflow reads the merge commit with `version:print_pull_request_number` and builds pre-release notes with `version:print_prerelease_notes`.

## Events API

`GET /api/domain_events` lists domain events in id order. Set `API_TOKEN` in the environment before starting the server. Pick a long random value, and do not commit it.

```sh
export API_TOKEN=choose-a-long-random-token
bin/rails server
```

```sh
curl -sS -D - -o /tmp/domain-events.json \
  -H "Authorization: Bearer $API_TOKEN" \
  "http://localhost:3000/api/domain_events?page=1"
```

`page` walks fixed pages of 500 events. `after` is an event id and returns the first page with a greater id. A full page sends `Cache-Control: max-age=31556952, private, immutable` and a `next_page` path. A short page sends `next_page` null and `Cache-Control: no-store`. The response is private because of the token. A shared gateway cache would need that token in its cache key. Emails in each payload are replaced with a stable fake address, and `password_digest` is replaced with one fixed digest of the fake-data password, `password`.

## Domain events

`USER_ID` is the user's id. `ACCOUNT_STREAM_ID` is that user's account stream id.

Persist a snapshot of the balance. One is also persisted after an append once 500 events have built up since the last snapshot, or once that snapshot is an hour old and a newer event exists:

```sh
bin/rails "ledger:snapshot[USER_ID,ACCOUNT_STREAM_ID]"
```

Publishing a domain event enqueues `ReplicaSyncJob`, except `entry.created`. A hand-added entry enqueues that job after it commits. The worker applies new domain events onto the replica and remembers the last event id there. A later run applies nothing new. Account balances are still rebuilt when read. Start the worker with the app, or on its own:

```sh
bin/dev
bin/jobs
```

Apply those events immediately, without the worker:

```sh
bin/rails replication:replay_new
```

Rebuild the replica from the first event. `Replication::ReplayAllEvents` clears the replica users, accounts, entries, imports, and the `read_replica` bookmark, then `Replication::ReplayNewEvents` applies every domain event.

```sh
bin/rails replication:replay_all
```

Check that those replica rows still match the primary. `Replication::VerifyReplication` compares each user, account, entry, and import id, plus the fields the projections copy. It prints `Replica matches primary` when they do. Otherwise it lists each mismatch and exits non-zero.

```sh
bin/rails replication:verify
```
