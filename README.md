# rails-ledger

Sample ledger app using Ruby on Rails

## Running the app

First-time setup installs gems, prepares the database, and starts the server. Add `--skip-server` to skip starting the server.

```sh
bin/setup
```

Start the server (Rails and the Tailwind watcher), then open http://localhost:3000.

```sh
bin/dev
```

There is no sign-up page yet. Open the console and create a login:

```sh
bin/rails console
```

```ruby
User.create!(email_address: "you@example.com", password: "your-password")
```

Run the tests:

```sh
bin/rails test
```

Lint HTML+ERB views with `bin/herb lint`.
