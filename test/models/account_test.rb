require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "balance_cents stays cached when an entry amount changes outside the event" do
    with_memory_cache do
      account = accounts(:checking)
      entry = account.entries.create!(description: "Paycheck", amount: "10.00")
      cached_balance = account.balance_cents

      entry.update_column(:amount_cents, entry.amount_cents + 250)

      assert_equal cached_balance, account.balance_cents
    end
  end
end
