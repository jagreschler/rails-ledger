# Accounts and entries

A signed-in user can add an account, open it, and record entries on it. The home page links to the accounts list. Each account shows its balance, and the account page lists its entries and has a form to add one. There is no edit or delete yet.

The account list, account page, and entry form use Tailwind. Text fields are full width, and the account list and entry table are readable.

The balance is the sum of the account's entries, shown as dollars. Amounts are stored as integer cents and may be positive or negative. A user only sees and changes their own accounts. Opening another user's account is not found.

Main files: `app/models/account.rb`, `app/models/entry.rb`, `app/controllers/accounts_controller.rb`, `app/controllers/entries_controller.rb`, `app/views/accounts/`, `app/views/entries/_form.html.erb`, `test/integration/accounts_test.rb`, `test/fixtures/accounts.yml`.
