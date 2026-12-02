require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "a reversal is listed immediately after the entry it reverses" do
    account = accounts(:checking)
    user = users(:one)
    paycheck = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "40.00")
    Entries::CreateEntry.call(account: account, description: "Groceries", amount: "-15.25")
    Entries::ReverseEntry.call(entry: paycheck, user: user)

    descriptions = account.grouped_entries.map(&:description)

    paycheck_index = descriptions.index("Paycheck")
    reversal_index = descriptions.index("Reversal of: Paycheck")
    groceries_index = descriptions.index("Groceries")
    assert_equal paycheck_index + 1, reversal_index
    assert groceries_index > reversal_index
  end
end
