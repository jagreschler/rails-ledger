# Accounts and entries

A signed-in user can add an account, open it, and record entries on it. The home page links to the accounts list. Each account shows its balance, and the account page lists its entries and has a form to add one. There is no edit or delete yet.

Saving an entry from that form updates the balance, the entries list, and the form in place with a Turbo Stream. The first entry replaces "No entries yet." with the table, and the form is blank again. A request that is not a Turbo Stream still redirects back to the account page. A validation error still re-renders the page with the messages.

The same save also publishes `entry.created` after commit. `EventHandlers::EntryCreated::BalanceCacheExpiry` expires that account's cached balance, then `EventHandlers::EntryCreated::AccountPageRefresh` enqueues `AccountPageRefreshJob`. The expiry runs before the job, so the job renders the new balance. Our own job loads entries at run time via `Account#newest_entries` so views only display and callers don't reach into entries. The account page subscribes to that account's stream, so every other open tab updates when the job runs. The form on those tabs is left alone.

The account list, account page, and entry form use Tailwind. Text fields are full width, and the account list and entry table are readable.

The balance is the sum of the account's entries, shown as dollars. `Account#balance_cents` reads it through `AccountBalanceCache`, which keeps the sum in `Rails.cache` for that account. Creating an entry expires the cache, so the next read sums again. Amounts are stored as integer cents and may be positive or negative. A user only sees and changes their own accounts. Opening another user's account is not found.

Main files: `app/models/account.rb`, `app/models/account_balance_cache.rb`, `app/models/entry.rb`, `app/events/entry_created.rb`, `app/events/event_handlers/entry_created/balance_cache_expiry.rb`, `app/events/event_handlers/entry_created/account_page_refresh.rb`, `app/jobs/account_page_refresh_job.rb`, `config/initializers/load_domain_event_handlers.rb`, `app/controllers/accounts_controller.rb`, `app/controllers/entries_controller.rb`, `app/views/accounts/`, `app/views/entries/_form.html.erb`, `app/views/entries/create.turbo_stream.erb`, `test/models/account_test.rb`, `test/models/account_balance_cache_test.rb`, `test/integration/accounts_test.rb`, `test/fixtures/accounts.yml`.
