require "test_helper"

class BankCsvExtractorTest < ActiveSupport::TestCase
  setup do
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    extractor = BankCsvExtractor.new(csv: csv_text)
    @rows = extractor.extract
  end

  test "it returns each row's raw date, description and signed dollar amount" do
    paycheck = @rows.find { |row| row[:description] == "Paycheck" }
    coffee = @rows.find { |row| row[:description] == "Coffee shop" }
    assert_equal "2026-11-15", paycheck[:date]
    assert_equal "1250.00", paycheck[:amount]
    assert_equal "2026-11-16", coffee[:date]
    assert_equal "-4.50", coffee[:amount]
  end

  test "it keeps a quoted comma and both identical purchases on the same day" do
    market = @rows.find { |row| row[:description] == "Market, downtown" }
    bus_fares = @rows.select { |row| row[:description] == "Bus fare" }
    assert_equal "Market, downtown", market[:description]
    assert_equal 2, bus_fares.size
  end

  test "it skips blank lines and keeps the spreadsheet row number" do
    csv_text = <<~CSV
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00

      2026-11-16,Coffee shop,-4.50

    CSV
    extractor = BankCsvExtractor.new(csv: csv_text)

    rows = extractor.extract

    assert_equal 2, rows.size
    paycheck = rows.first
    coffee = rows.last
    assert_equal "Paycheck", paycheck[:description]
    assert_equal 2, paycheck[:row_number]
    assert_equal "Coffee shop", coffee[:description]
    assert_equal 4, coffee[:row_number]
  end

  test "a file without the Date, Description, Amount header is rejected" do
    csv_text = "2026-11-15,Paycheck,1250.00\n"
    extractor = BankCsvExtractor.new(csv: csv_text)

    assert_raises(BankCsvExtractor::MissingHeader) do
      extractor.extract
    end
  end

  test "a quoted line break keeps the later row's spreadsheet row number" do
    csv_text = <<~CSV
      Date,Description,Amount
      2026-11-15,"Pay
      check",1250.00
      2026-11-16,Coffee shop,-4.50
    CSV
    extractor = BankCsvExtractor.new(csv: csv_text)

    rows = extractor.extract

    coffee = rows.last
    assert_equal "Coffee shop", coffee[:description]
    assert_equal 3, coffee[:row_number]
  end
end
