require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "a reversal is listed directly above the entry it reverses" do
    account = accounts(:checking)
    user = users(:one)
    paycheck = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "40.00")
    Entries::CreateEntry.call(account: account, description: "Groceries", amount: "-15.25")
    Entries::ReverseEntry.call(entry: paycheck, user: user)

    groups = account.grouped_entries
    groceries_group = groups.first
    paycheck_group = groups.last

    assert_equal [ "Groceries" ], groceries_group.map(&:description)
    assert_equal [ "Reversal of: Paycheck", "Paycheck" ], paycheck_group.map(&:description)
  end
end
