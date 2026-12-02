require "test_helper"

class AccountsTest < ActionDispatch::IntegrationTest
  test "a user can create an account and see it listed" do
    sign_in_as users(:one)

    get root_path
    assert_select "a[href=?]", accounts_path, "Accounts"

    get new_account_path
    assert_response :success

    post accounts_path, params: { account: { name: "Emergency fund" } }

    created_account = users(:one).accounts.find_by!(name: "Emergency fund")
    label = "#{created_account.name} (#{created_account.id})"
    assert_redirected_to account_path(created_account)

    follow_redirect!
    assert_select "h1", label
    created_on = created_account.created_at.strftime("%b %-d, %Y")
    assert_select "p", "Created #{created_on}"

    get accounts_path
    assert_response :success
    assert_select "li", text: /Emergency fund/ do
      assert_select "a", label
      assert_select ".balance", "$0.00"
    end
  end

  test "a blank account name is rejected" do
    sign_in_as users(:one)

    post accounts_path, params: { account: { name: "" } }

    assert_response :unprocessable_entity
    assert_select "li", "Name can't be blank"
  end

  test "adding an entry as a turbo stream replaces the balance with the new amount" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "125.40" }
    }, as: :turbo_stream

    assert_turbo_stream action: "replace", target: dom_id(account, :balance) do
      assert_select "template .balance", text: "Balance: $125.40"
    end

    assert_turbo_stream action: "replace", target: dom_id(account, :entry_form) do
      assert_select "template input[name=?]", "entry[description]" do |inputs|
        assert inputs.first["value"].blank?
      end
      assert_select "template input[name=?]", "entry[amount]" do |inputs|
        assert inputs.first["value"].blank?
      end
    end
  end

  test "the first entry replaces the empty message with the entry table" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "10.00" }
    }, as: :turbo_stream

    assert_turbo_stream action: "replace", target: dom_id(account, :entries) do
      assert_select "template p", text: "No entries yet.", count: 0
      assert_select "template td", text: "Paycheck"
      assert_select "template td", text: "$10.00"
    end
  end

  test "a user can record an entry and the balance shows the new total" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "125.40" }
    }

    assert_redirected_to account_path(account)
    follow_redirect!
    assert_response :success
    assert_select "td", "Paycheck"
    assert_select ".balance", "Balance: $125.40"

    get accounts_path
    assert_select "li", text: /#{account.name}/ do
      assert_select ".balance", "$125.40"
    end
  end

  test "positive and negative entries add up in the balance" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "40.00" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }

    get account_path(account)

    assert_response :success
    assert_select "td", "Paycheck"
    assert_select "td", "$40.00"
    assert_select "td", "Groceries"
    assert_select "td", "-$15.25"
    assert_select ".balance", "Balance: $24.75"
  end

  test "the add entry form comes before the scrolling entries list" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "10.00" }
    }

    get account_path(account)

    form_id = dom_id(account, :entry_form)
    entries_id = dom_id(account, :entries)
    page = response.body
    form_at = page.index(%(id="#{form_id}"))
    entries_at = page.index(%(id="#{entries_id}"))
    assert_operator form_at, :<, entries_at

    header_at = page.index("entries-header")
    scroll_at = page.index("entries-scroll")
    assert_operator header_at, :<, scroll_at

    assert_select "##{entries_id} .entries-header th", text: "Date"
    assert_select "##{entries_id} .entries-header col", count: 6
    assert_select "##{entries_id} .entries-scroll th", count: 0
    assert_select "##{entries_id} .entries-scroll tr.entry-line"
    assert_select "##{entries_id} .entries-scroll > table > colgroup > col", count: 6
  end

  test "each row shows the running balance and the newest matches the account" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Paycheck", amount: "40.00" }
    }
    post account_entries_path(account), params: {
      entry: { description: "Groceries", amount: "-15.25" }
    }

    get account_path(account)

    assert_select "th", "Balance"
    assert_select "p.balance", "Balance: $24.75"

    rows = css_select("tr.entry-line")
    groceries_row = rows.find { |row| row.text.include?("Groceries") }
    paycheck_row = rows.find { |row| row.text.include?("Paycheck") }
    assert_equal "$24.75", groceries_row.css(".entry-balance").sole.text.strip
    assert_equal "$40.00", paycheck_row.css(".entry-balance").sole.text.strip

    top_balance = css_select(".entry-balance").first.text.strip
    assert_equal "Balance: #{top_balance}", css_select("p.balance").sole.text
  end

  test "a user cannot see or change another user's account" do
    sign_in_as users(:one)
    other_account = accounts(:savings)

    get accounts_path
    assert_select "a[href=?]", account_path(other_account), count: 0

    get account_path(other_account)
    assert_response :not_found

    post account_entries_path(other_account), params: {
      entry: { description: "Not mine", amount: "1.00" }
    }
    assert_response :not_found
  end

  test "a blank entry description is rejected" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "", amount: "10.00" }
    }

    assert_response :unprocessable_entity
    assert_select "li", "Description can't be blank"
    assert_select ".balance", "Balance: $0.00"
  end

  test "a blank entry amount is rejected" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Mystery", amount: "" }
    }

    assert_response :unprocessable_entity
    assert_select "li", "Amount can't be blank"
    assert_select ".balance", "Balance: $0.00"
  end

  test "creating an entry updates the shown balance after it was cached" do
    sign_in_as users(:one)
    account = accounts(:checking)
    clear_messages account.to_gid_param

    with_memory_cache do
      get account_path(account)
      assert_select ".balance", "Balance: $0.00"

      assert_enqueued_jobs 1, only: AccountPageRefreshJob do
        post account_entries_path(account), params: {
          entry: { description: "Paycheck", amount: "18.00" }
        }
      end

      streams = nil
      assert_turbo_stream_broadcasts account, count: 2 do
        perform_enqueued_jobs
        streams = capture_turbo_stream_broadcasts(account)
      end

      balance = streams.find { |stream| stream["target"] == dom_id(account, :balance) }
      assert_select balance, "template .balance", text: "Balance: $18.00"

      follow_redirect!
      assert_select ".balance", "Balance: $18.00"
    end
  end

  test "creating an entry broadcasts the balance and entries for that account" do
    sign_in_as users(:one)
    account = accounts(:checking)
    other_account = accounts(:savings)
    clear_messages other_account.to_gid_param
    clear_messages account.to_gid_param

    assert_enqueued_jobs 1, only: AccountPageRefreshJob do
      post account_entries_path(account), params: {
        entry: { description: "Paycheck", amount: "20.00" }
      }, as: :turbo_stream
    end

    assert_no_turbo_stream_broadcasts other_account
    assert_no_turbo_stream_broadcasts account

    streams = nil

    assert_no_turbo_stream_broadcasts other_account do
      assert_turbo_stream_broadcasts account, count: 2 do
        perform_enqueued_jobs
        streams = capture_turbo_stream_broadcasts(account)
      end
    end

    balance = streams.find { |stream| stream["target"] == dom_id(account, :balance) }
    assert_equal "replace", balance["action"]
    assert_select balance, "template .balance"

    entries = streams.find { |stream| stream["target"] == dom_id(account, :entries) }
    assert_equal "replace", entries["action"]
    assert_select entries, "template table"

    form = streams.find { |stream| stream["target"] == dom_id(account, :entry_form) }
    assert_nil form

    get account_path(account)
    source = css_select("turbo-cable-stream-source").sole
    assert_equal "Turbo::StreamsChannel", source["channel"]
    assert_equal account.to_gid_param, Turbo.signed_stream_verifier.verified(source["signed-stream-name"])
  end

  test "a queued refresh includes an entry added before the job runs" do
    sign_in_as users(:one)
    account = accounts(:checking)

    assert_enqueued_jobs 1, only: AccountPageRefreshJob do
      post account_entries_path(account), params: {
        entry: { description: "Paycheck", amount: "20.00" }
      }, as: :turbo_stream
    end

    account.entries.create!(description: "Import", amount: "5.00", stream_id: SecureRandom.uuid)

    streams = nil
    assert_turbo_stream_broadcasts account do
      perform_enqueued_jobs
      streams = capture_turbo_stream_broadcasts(account)
    end

    entries_streams = streams.select { |stream| stream["target"] == dom_id(account, :entries) }
    assert entries_streams.any?
    entries_streams.each do |stream|
      assert_select stream, "template td", text: "Import"
    end
  end

  test "a rejected entry does not broadcast to the account" do
    sign_in_as users(:one)
    account = accounts(:checking)
    clear_messages account.to_gid_param

    assert_no_enqueued_jobs only: AccountPageRefreshJob do
      assert_no_turbo_stream_broadcasts account do
        post account_entries_path(account), params: {
          entry: { description: "", amount: "10.00" }
        }, as: :turbo_stream
      end
    end
  end

  test "an amount that is not a number is rejected" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_entries_path(account), params: {
      entry: { description: "Mystery", amount: "abc" }
    }

    assert_response :unprocessable_entity
    assert_select "li", "Amount is not a number"
    assert_select ".balance", "Balance: $0.00"
  end
end
