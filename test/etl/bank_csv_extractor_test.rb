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

  test "a missing or invalid date comes back as nil" do
    csv_text = <<~CSV
      Date,Description,Amount
      ,Paycheck,10.00
      not-a-date,Coffee,-1.00
    CSV
    query = BankCsvRowsQuery.new(csv: csv_text)

    rows = query.read_rows

    assert_nil rows.first[:occurred_on]
    assert_equal 2, rows.first[:row_number]
    assert_nil rows.last[:occurred_on]
    assert_equal 3, rows.last[:row_number]
  end

  test "it skips blank lines and keeps the spreadsheet row number" do
    csv_text = <<~CSV
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00

      2026-11-16,Coffee shop,-4.50

    CSV
    query = BankCsvRowsQuery.new(csv: csv_text)

    rows = query.read_rows

    assert_equal 2, rows.size
    paycheck = rows.first
    coffee = rows.last
    assert_equal "Paycheck", paycheck[:description]
    assert_equal 2, paycheck[:row_number]
    assert_equal "Coffee shop", coffee[:description]
    assert_equal 4, coffee[:row_number]
  end

  test "a quoted line break keeps the later row's spreadsheet row number" do
    csv_text = <<~CSV
      Date,Description,Amount
      2026-11-15,"Pay
      check",1250.00
      2026-11-16,Coffee shop,-4.50
    CSV
    query = BankCsvRowsQuery.new(csv: csv_text)

    rows = query.read_rows

    coffee = rows.last
    assert_equal "Coffee shop", coffee[:description]
    assert_equal 3, coffee[:row_number]
  end
end
