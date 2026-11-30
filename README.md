# rails-ledger

Sample ledger app using Ruby on Rails

## Setup and server

Install gems and prepare the database. Add `--skip-server` to stop before the server starts.

```sh
bin/setup
```

Run the app locally. `bin/dev` starts Rails and the Tailwind watcher, so CSS reloads on its own. Open http://localhost:3000.

```sh
bin/dev
```

There is no sign-up page. Create a login in the console:

```sh
bin/rails console
```

```ruby
CreateUser.call(email_address: "you@example.com", password: "your-password")
```

That records a `user.created` event. The users table is updated from the event. Change an email or password the same way, with `ChangeUserEmail.call(user:, email_address:)` and `ChangeUserPassword.call(user:, password:)`.

## Tests and lint

```sh
bin/rails test
bin/rubocop
bin/herb lint
bin/rails zeitwerk:check
bin/ci
```

`bin/ci` also runs the gem audit, the importmap audit, and Brakeman.

## Domain events

`USER_ID` is the user's id. `STREAM_ID` is that user's account stream id.

Persist a snapshot of the balance. One is also persisted after an append once 500 events have built up since the last snapshot, or once that snapshot is an hour old and a newer event exists:

```sh
bin/rails "ledger:snapshot[USER_ID,STREAM_ID]"
```

Print the balance rebuilt from that user's events. A snapshot is used when one exists:

```sh
bin/rails "ledger:balance[USER_ID,STREAM_ID]"
```

Apply new domain events onto the read model and remember the last event id. Run it again and it applies nothing new. Account balances are still rebuilt when read.

```sh
bin/rails events:replay_new
```

Call the tail feed while signed in. `after` is a `created_at` timestamp. `event_type` and `stream_type` are optional. The response is that user's events, including events on their own user stream.

```sh
curl -b "session_id=<signed session cookie>" "http://localhost:3000/domain_events?after=2026-11-30T00:00:00Z&event_type=account.deposited&stream_type=account"
```
