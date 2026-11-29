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
