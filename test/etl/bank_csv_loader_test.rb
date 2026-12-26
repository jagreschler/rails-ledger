require "test_helper"

class BankCsvLoaderTest < ActiveSupport::TestCase
  test "it creates an entry for each transformed row" do
    account = accounts(:checking)
    rows = [
      {
        row_number: 2,
        occurred_on: Date.new(2026, 11, 15),
        description: "Paycheck",
        amount: "1250.00",
        amount_cents: 125_000
      }
    ]
    import_stream_id = SecureRandom.uuid
    loader = BankCsvLoader.new(account: account, rows: rows, import_stream_id: import_stream_id)

    created_entries = loader.load

    assert_equal 1, created_entries.size
    paycheck = created_entries.first
    assert_equal "Paycheck", paycheck.description
    assert_equal Date.new(2026, 11, 15), paycheck.occurred_on
    assert_equal 125_000, paycheck.amount_cents
  end

  test "a second load of the same rows adds nothing" do
    account = accounts(:checking)
    rows = [
      {
        row_number: 2,
        occurred_on: Date.new(2026, 11, 16),
        description: "Coffee shop",
        amount: "-4.50",
        amount_cents: -450
      }
    ]
    import_stream_id = SecureRandom.uuid
    loader = BankCsvLoader.new(account: account, rows: rows, import_stream_id: import_stream_id)

    loader.load
    second_created = loader.load

    assert_equal 0, second_created.size
    assert_equal 1, account.entries.count
  end
end
