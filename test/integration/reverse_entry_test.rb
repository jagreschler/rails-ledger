require "test_helper"

class ReverseEntryFlowTest < ActionDispatch::IntegrationTest
  test "reversing an entry nets the balance to zero and removes Reverse" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "10.00" }
    }
    entry = account.entries.find_by!(description: "Paycheck")

    get account_path(account)
    assert_select "button", "Reverse"

    post reverse_account_entry_path(account, entry)
    assert_redirected_to account_path(account)

    follow_redirect!
    assert_select ".balance", "Balance: $0.00"
    assert_select "td", "Paycheck"
    assert_select "td", "Reversal of: Paycheck"
    assert_select "td", "$10.00"
    assert_select "td", "-$10.00"
    assert_select "td", text: "Reversed", count: 2
    assert_select "button", text: "Reverse", count: 0
  end

  test "a second reverse is refused and the balance stays zero" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "10.00" }
    }
    entry = account.entries.find_by!(description: "Paycheck")
    post reverse_account_entry_path(account, entry)

    post reverse_account_entry_path(account, entry)

    assert_redirected_to account_path(account)
    follow_redirect!
    assert_select "div", "An entry can be reversed only once"
    assert_select ".balance", "Balance: $0.00"
    assert_equal 2, account.entries.count
  end

  test "a reversed pair is grouped and another entry still has Reverse" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "40.00" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }
    paycheck = account.entries.find_by!(description: "Paycheck")

    post reverse_account_entry_path(account, paycheck)
    follow_redirect!

    descriptions = css_select("tbody tr").map { |row| row.css("td")[1].text.strip }
    assert_equal [ "Groceries", "Reversal of: Paycheck", "Paycheck" ], descriptions
    assert_select "button", text: "Reverse", count: 1
    assert_select ".balance", "Balance: -$15.25"
  end

  test "an entry shows the date and time it was recorded" do
    sign_in_as users(:one)
    account = accounts(:checking)
    recorded_at = Time.utc(2026, 12, 2, 5, 19, 0)

    travel_to recorded_at do
      post account_entries_path(account), params: {
        entry: { description: "Paycheck", amount: "10.00" }
      }
    end

    follow_redirect!
    assert_select "th", "Date"
    assert_select "td", "Dec 2, 2026, 12:19 AM"
  end

  test "a user cannot reverse another user's entry" do
    other_account = accounts(:savings)
    entry = Entries::CreateEntry.call(account: other_account, description: "Deposit", amount: "5.00")
    sign_in_as users(:one)

    post reverse_account_entry_path(other_account, entry)

    assert_response :not_found
    assert_nil entry.reload.reversal_initiated_at
  end
end
