require "test_helper"

class BankCsvRowsQueryTest < ActiveSupport::TestCase
  setup do
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    query = BankCsvRowsQuery.new(csv: csv_text)
    @rows = query.read_rows
  end

  test "it returns each row's date, description and signed dollar amount" do
    paycheck = @rows.find { |row| row[:description] == "Paycheck" }
    coffee = @rows.find { |row| row[:description] == "Coffee shop" }
    assert_equal Date.new(2026, 11, 15), paycheck[:occurred_on]
    assert_equal "1250.00", paycheck[:amount]
    assert_equal Date.new(2026, 11, 16), coffee[:occurred_on]
    assert_equal "-4.50", coffee[:amount]
  end

  test "it keeps a quoted comma and both identical purchases on the same day" do
    market = @rows.find { |row| row[:description] == "Market, downtown" }
    bus_fares = @rows.select { |row| row[:description] == "Bus fare" }
    assert_equal "Market, downtown", market[:description]
    assert_equal 2, bus_fares.size
  end
end
