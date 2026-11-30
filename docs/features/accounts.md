# Accounts and entries

A signed-in user can add an account, open it, and record entries on it. The home page links to the accounts list. Each account shows its balance, and the account page lists its entries and has a form to add one. There is no edit or delete yet.

Saving an entry from that form updates the balance, the entries list, and the form in place with a Turbo Stream. The first entry replaces "No entries yet." with the table, and the form is blank again. A request that is not a Turbo Stream still redirects back to the account page. A validation error still re-renders the page with the messages.

The same save also publishes `entry.created` after commit. `EventHandlers::EntryCreated::AccountPageRefresh` enqueues a background job that refreshes the balance and the entries list on that account's stream. The account page subscribes to that stream, so every other open tab on the account updates when the job runs. The form on those tabs is left alone. The entries list renders from the entries passed into the partial, which is what the broadcast has available.

The account list, account page, and entry form use Tailwind. Text fields are full width, and the account list and entry table are readable.

The balance is the sum of the account's entries, shown as dollars. Amounts are stored as integer cents and may be positive or negative. A user only sees and changes their own accounts. Opening another user's account is not found.

Main files: `app/models/account.rb`, `app/models/entry.rb`, `app/events/entry_created.rb`, `app/events/event_handlers/entry_created/account_page_refresh.rb`, `config/initializers/load_domain_event_handlers.rb`, `app/controllers/accounts_controller.rb`, `app/controllers/entries_controller.rb`, `app/views/accounts/`, `app/views/entries/_form.html.erb`, `app/views/entries/create.turbo_stream.erb`, `test/integration/accounts_test.rb`, `test/fixtures/accounts.yml`.
