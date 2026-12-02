# Accounts and entries

A signed-in user can add an account, open it, and record entries on it. The home page links to the accounts list. Each account shows its balance, and the account page lists its entries and has a form to add one. An entry is not edited or deleted. A mistake is fixed by reversing it: `Entries::ReverseEntry.call(entry:, user:)` appends `entry.reversed` and adds a new entry for the opposite amount on the same account. The description is "Reversal of: " plus the original description. A reversal cannot be reversed, an entry can be reversed only once, and a user can reverse only their own entries.

Saving an entry from that form updates the balance, the entries list, and the form in place with a Turbo Stream. The first entry replaces "No entries yet." with the table, and the form is blank again. A request that is not a Turbo Stream still redirects back to the account page. A validation error still re-renders the page with the messages.

The same save also publishes `entry.created` after commit. `EventHandlers::EntryCreated::BalanceCacheExpiry` expires that account's cached balance, then `EventHandlers::EntryCreated::AccountPageRefresh` enqueues `AccountPageRefreshJob`. The expiry runs before the job, so the job renders the new balance. Our own job loads entries at run time via `Account#grouped_entries` so views only display and callers don't reach into entries. The account page subscribes to that account's stream, so every other open tab updates when the job runs. The form on those tabs is left alone.

The entries list shows Reverse on an entry that has not been reversed and is not itself a reversal. A reversed entry and its reversal are marked Reversed and listed together. Each row also shows when it was recorded, in the app time zone (Eastern), with the `:entry` time format, such as "Dec 2, 2026, 12:19 AM". `Account#grouped_entries` sorts the rows already loaded for that account:

```ruby
entries.sort_by { |entry| [ -(entry.reversal_of_id || entry.id), -entry.id ] }
```

Both numbers are negated, and the sort is ascending, so a larger id comes first. The first number is the group id: a reversal uses `reversal_of_id`, and every other entry uses its own id. Negating it keeps a newer group above an older one, and it gives the reversal the same group as its original, so the pair stays together. The second number is the row's own id, also negated, so within that pair the reversal (the higher id) is listed directly above its original. Every row is newest first. Arrays compare element by element. The comparison is integer, which keeps 99 before 105 when the sign is the same. A string key would compare character by character, so "105" would sort before "99" unless the numbers were zero-padded. Grouping uses this sort only. It does not run another query to find the partner.

`reversal_initiated_at` is written on both rows, and `reversal_of_id` is written only on the reversal, when `EntryProjection` applies `entry.reversed`. The page reads those columns from the rows it already loaded. The projection writes them once, at the time of the event, so opening the page does not look the status up again.

The account list, account page, and entry form use Tailwind. Text fields are full width, and the account list and entry table are readable.

The balance is the sum of the account's entries, shown as dollars. `Account#balance_cents` reads it through `AccountBalanceCache`, which keeps the sum in `Rails.cache` for that account. Creating an entry expires the cache, so the next read sums again. Amounts are stored as integer cents and may be positive or negative. A user only sees and changes their own accounts. Opening another user's account is not found.

Main files: `app/models/account.rb`, `app/caches/account_balance_cache.rb`, `app/models/entry.rb`, `app/commands/entries/create_entry.rb`, `app/commands/entries/reverse_entry.rb`, `app/projections/entry_projection.rb`, `app/events/entry_created.rb`, `app/events/event_handlers/entry_created/balance_cache_expiry.rb`, `app/events/event_handlers/entry_created/account_page_refresh.rb`, `app/jobs/account_page_refresh_job.rb`, `config/initializers/load_domain_event_handlers.rb`, `app/controllers/accounts_controller.rb`, `app/controllers/entries_controller.rb`, `app/helpers/entries_helper.rb`, `app/views/accounts/`, `app/views/entries/_form.html.erb`, `app/views/entries/create.turbo_stream.erb`, `test/caches/account_balance_cache_test.rb`, `test/integration/accounts_test.rb`, `test/integration/reverse_entry_test.rb`, `test/fixtures/accounts.yml`.
