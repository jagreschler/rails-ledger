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
    assert_select "summary", text: /Paycheck/
    assert_select "td", "Reversal of: Paycheck"
    assert_select "summary", text: /\$10\.00/
    assert_select "td", "-$10.00"
    assert_select "summary", text: /Reversed/
    reversal_rows = css_select("details.entry-pair tr.entry-line")
    reversal_row = reversal_rows.sole
    reversal_text = reversal_row.text
    assert_includes reversal_text, "Reversed"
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

    descriptions = css_select("tr.entry-line").map { |row| row.css("td.entry-description").text.strip }
    assert_equal [ "Groceries", "Reversal of: Paycheck" ], descriptions
    assert_select "summary", text: /Paycheck/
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

  test "a reversed pair strikes through its amounts" do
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

    pair = css_select("details.entry-pair").sole
    struck_amounts = pair.css(".line-through").map { |node| node.text.strip }
    assert_equal [ "$40.00", "-$40.00" ], struck_amounts

    groceries_row = css_select("tr.entry-line").find { |row| row.text.include?("Groceries") }
    groceries_amount = groceries_row.css("td")[3]
    assert_not_includes groceries_amount["class"].to_s.split, "line-through"
  end

  test "an expanded pair shows the original description once" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }
    groceries = account.entries.find_by!(description: "Groceries")
    post reverse_account_entry_path(account, groceries)
    follow_redirect!

    pair = css_select("details.entry-pair").sole
    cells = pair.css("td")
    original_labels = cells.select do |node|
      cell_text = node.text
      cell_text.strip == "Groceries"
    end
    reversal_labels = cells.select do |node|
      cell_text = node.text
      cell_text.strip == "Reversal of: Groceries"
    end
    assert_equal 1, original_labels.size
    assert_equal 1, reversal_labels.size
  end

  test "a reversed pair is collapsed and shares one stripe" do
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

    pair = css_select("details.entry-pair").sole
    assert pair["open"].blank?

    summary = pair.css("summary").sole
    assert_equal "+", summary.css(".entry-pair-closed").sole.text
    assert_equal "−", summary.css(".entry-pair-open").sole.text
    assert_includes summary.text, "Paycheck"
    assert_not_includes summary.text, "Reversal of:"

    pair_rows = pair.css("tr.entry-line")
    assert_equal 1, pair_rows.size
    pair_stripe = entry_group_stripe(pair_rows.first)
    assert pair_stripe.present?
    pair_rows.each do |row|
      assert_equal pair_stripe, entry_group_stripe(row)
    end

    summary_row = css_select("tr.entry-pair-summary").sole
    assert_equal pair_stripe, entry_group_stripe(summary_row)

    groceries_row = css_select("tr.entry-line").find { |row| row.text.include?("Groceries") }
    assert entry_group_stripe(groceries_row).present?
    assert_not_equal pair_stripe, entry_group_stripe(groceries_row)
    assert_select "details.entry-pair tr.entry-line", text: /Groceries/, count: 0
  end

  test "a reversed pair shows the balance after a net of zero" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "100.00" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Coffee", amount: "-4.50" }
    }
    paycheck = account.entries.find_by!(description: "Paycheck")
    post reverse_account_entry_path(account, paycheck)
    follow_redirect!

    assert_select "p.balance", "Balance: -$19.75"
    assert_select "th", "Balance"

    coffee_row = css_select("tr.entry-line").find { |row| row.text.include?("Coffee") }
    groceries_row = css_select("tr.entry-line").find { |row| row.text.include?("Groceries") }
    assert_equal "-$19.75", coffee_row.css(".entry-balance").sole.text.strip
    assert_equal "-$15.25", groceries_row.css(".entry-balance").sole.text.strip

    pair = css_select("details.entry-pair").sole
    summary_balance = pair.css("summary .entry-balance").sole.text.strip
    reversal_row = pair.css("tr.entry-line").sole
    assert_equal "$0.00", summary_balance
    assert_equal "$0.00", reversal_row.css(".entry-balance").sole.text.strip

    top_balance = css_select(".entry-balance").first.text.strip
    assert_equal "Balance: #{top_balance}", css_select("p.balance").sole.text
  end

  test "running balances do not add a query per row" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Rent", amount: "5.00" }
    }
    one_entry_queries = count_sql_queries { get account_path(account) }

    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Bonus", amount: "8.00" }
    }
    bonus = account.entries.find_by!(description: "Bonus")
    post reverse_account_entry_path(account, bonus)

    many_entry_queries = count_sql_queries { get account_path(account) }
    assert_equal one_entry_queries, many_entry_queries

    assert_select "th", "Balance"
    top_balance = css_select(".entry-balance").first.text.strip
    assert_equal "Balance: #{top_balance}", css_select("p.balance").sole.text
  end

  test "showing more entries does not add a query per row" do
    sign_in_as users(:one)
    account = accounts(:checking)
    post account_entries_path(account), params: {
      entry: { description: "Rent", amount: "5.00" }
    }
    one_entry_queries = count_sql_queries { get account_path(account) }

    post account_entries_path(account), params: {
      entry: { description: "Bonus", amount: "8.00" }
    }
    bonus = account.entries.find_by!(description: "Bonus")
    post reverse_account_entry_path(account, bonus)

    many_entry_queries = count_sql_queries { get account_path(account) }
    assert_equal one_entry_queries, many_entry_queries
  end

  test "a live refresh renders the collapsed pair and its shared stripe" do
    sign_in_as users(:one)
    account = accounts(:checking)
    clear_messages account.to_gid_param

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "10.00" }
    }
    perform_enqueued_jobs
    clear_messages account.to_gid_param

    paycheck = account.entries.find_by!(description: "Paycheck")
    assert_enqueued_jobs 1, only: AccountPageRefreshJob do
      post reverse_account_entry_path(account, paycheck)
    end

    streams = nil
    assert_turbo_stream_broadcasts account do
      perform_enqueued_jobs
      streams = capture_turbo_stream_broadcasts(account)
    end

    entries_stream = streams.find { |stream| stream["target"] == dom_id(account, :entries) }
    assert_select entries_stream, "template details.entry-pair", count: 1
    assert_select entries_stream, "template details.entry-pair[open]", count: 0

    pair_rows = css_select(entries_stream, "template details.entry-pair tr.entry-line")
    assert_equal 1, pair_rows.size
    pair_stripe = entry_group_stripe(pair_rows.first)
    assert pair_stripe.present?
    pair_rows.each do |row|
      assert_equal pair_stripe, entry_group_stripe(row)
    end
  end

  test "a user cannot reverse another user's entry" do
    other_account = accounts(:savings)
    entry = Entries::CreateEntry.call(account: other_account, description: "Deposit", amount: "5.00")
    sign_in_as users(:one)

    post reverse_account_entry_path(other_account, entry)

    assert_response :not_found
    assert_nil entry.reload.reversal_initiated_at
  end

  private
    def entry_group_stripe(row)
      class_names = row["class"].to_s.split
      class_names.find { |name| name.start_with?("entry-group-") }
    end

    def count_sql_queries
      queries = []
      subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |_name, _started, _finished, _id, payload|
        if payload[:name] != "SCHEMA" && payload[:sql].present?
          queries << payload[:sql]
        end
      end

      yield
      queries.size
    ensure
      ActiveSupport::Notifications.unsubscribe(subscriber)
    end
end
