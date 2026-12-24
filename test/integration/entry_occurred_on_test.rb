require "test_helper"

class EntryOccurredOnTest < ActionDispatch::IntegrationTest
  test "a dated entry shows the bank date and an undated entry shows when it was recorded" do
    sign_in_as users(:one)
    account = accounts(:checking)
    recorded_at = Time.utc(2026, 12, 2, 5, 19, 0)
    bank_date = Date.new(2026, 11, 15)

    travel_to recorded_at do
      Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "10.00")
      Entries::CreateEntry.call(
        account: account,
        description: "Groceries",
        amount: "-15.25",
        occurred_on: bank_date
      )
    end

    get account_path(account)

    paycheck_row = css_select("tr.entry-line").find { |row| row.text.include?("Paycheck") }
    groceries_row = css_select("tr.entry-line").find { |row| row.text.include?("Groceries") }
    paycheck_date = paycheck_row.css("td")[1].text.strip
    groceries_date = groceries_row.css("td")[1].text.strip
    descriptions = css_select("tr.entry-line td.entry-description").map { |cell| cell.text.strip }
    assert_equal "Dec 2, 2026, 12:19 AM", paycheck_date
    assert_equal "Nov 15, 2026", groceries_date
    assert_equal [ "Groceries", "Paycheck" ], descriptions
  end

  test "a reversed pair shows the original bank date and the reversal recorded time" do
    sign_in_as users(:one)
    account = accounts(:checking)
    user = users(:one)
    original_recorded_at = Time.utc(2026, 12, 2, 5, 19, 0)
    reversal_recorded_at = Time.utc(2026, 12, 3, 5, 19, 0)
    bank_date = Date.new(2026, 11, 15)

    entry = nil
    travel_to original_recorded_at do
      entry = Entries::CreateEntry.call(
        account: account,
        description: "Paycheck",
        amount: "10.00",
        occurred_on: bank_date
      )
    end
    travel_to reversal_recorded_at do
      Entries::ReverseEntry.call(entry: entry, user: user)
    end

    get account_path(account)

    pair = css_select("details.entry-pair").sole
    summary_date = pair.css("summary td")[1].text.strip
    reversal_row = pair.css("tr.entry-line").sole
    reversal_date = reversal_row.css("td")[1].text.strip
    reversal = account.entries.find_by!(description: "Reversal of: Paycheck")
    assert_equal "Nov 15, 2026", summary_date
    assert_equal "Dec 3, 2026, 12:19 AM", reversal_date
    assert_nil reversal.occurred_on
    assert_equal bank_date, entry.reload.occurred_on
  end

  test "the add entry form has no bank date field" do
    sign_in_as users(:one)
    account = accounts(:checking)

    get account_path(account)

    assert_select "input[name=?]", "entry[occurred_on]", count: 0
    assert_select "input[name=?]", "entry[description]"
    assert_select "input[name=?]", "entry[amount]"
  end
end
