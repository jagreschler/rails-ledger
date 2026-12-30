require "test_helper"

class Entries::ImportBankCsvTest < ActiveSupport::TestCase
  test "importing the same CSV twice adds each row only once" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    first_created = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    second_created = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")

    assert_equal 5, first_created.size
    assert_equal 0, second_created.size
    assert_equal 5, account.entries.count
  end

  test "each imported entry keeps its bank date, description and amount" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    created_entries = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")

    paycheck = created_entries.find { |entry| entry.description == "Paycheck" }
    coffee = created_entries.find { |entry| entry.description == "Coffee shop" }
    assert_equal Date.new(2026, 11, 15), paycheck.occurred_on
    assert_equal 125_000, paycheck.amount_cents
    assert_equal Date.new(2026, 11, 16), coffee.occurred_on
    assert_equal(-450, coffee.amount_cents)
  end

  test "two identical purchases on the same day both land" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")

    bus_fares = account.entries.where(description: "Bus fare", occurred_on: Date.new(2026, 11, 18))
    assert_equal 2, bus_fares.count
    assert_equal [ -250, -250 ], bus_fares.map(&:amount_cents)
  end

  test "an overlapping second file adds only its new rows" do
    account = accounts(:checking)
    first_csv = <<~CSV
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00
      2026-11-16,Coffee shop,-4.50
    CSV
    second_csv = <<~CSV
      Date,Description,Amount
      2026-11-16,Coffee shop,-4.50
      2026-11-19,Bookstore,-12.00
    CSV

    Entries::ImportBankCsv.call(account: account, csv: first_csv, filename: "first.csv")
    created_entries = Entries::ImportBankCsv.call(account: account, csv: second_csv, filename: "second.csv")

    assert_equal 1, created_entries.size
    added = created_entries.first
    assert_equal "Bookstore", added.description
    assert_equal Date.new(2026, 11, 19), added.occurred_on
    assert_equal(-1200, added.amount_cents)
    assert_equal 3, account.entries.count
  end

  test "a file with bad rows adds nothing and lists every bad row" do
    account = accounts(:checking)
    csv_text = <<~CSV
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00
      not-a-date,Paycheck,10.00
      2026-11-16,,-4.50
      2026-11-17,Coffee,
      2026-11-18,Bus,abc
    CSV

    error = assert_no_difference -> { account.entries.count } do
      assert_raises(Entries::ImportBankCsv::Refused) do
        Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
      end
    end

    assert_includes error.message, "Row 3: date is missing or not an ISO date"
    assert_includes error.message, "Row 4: Description can't be blank"
    assert_includes error.message, "Row 5: Amount can't be blank"
    assert_includes error.message, "Row 6: Amount is not a number"
  end

  test "a file without the bank CSV header is refused and records nothing" do
    account = accounts(:checking)
    csv_text = "2026-11-15,Paycheck,1250.00\n"

    error = assert_raises(Entries::ImportBankCsv::Refused) do
      Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    end

    assert_equal "The file must start with the header Date,Description,Amount.", error.message
    assert_equal 0, account.entries.count
    assert_equal 0, Import.where(account_id: account.id).count
  end

  test "a file that is not a valid UTF-8 CSV is refused" do
    account = accounts(:checking)
    malformed = "Date,Description,Amount\n\"unclosed"
    unquoted = "Date,Description,Amount\n2026-11-15,Caf\xE9,-4.50\n".dup.force_encoding("UTF-8")
    quoted = "Date,Description,Amount\n2026-11-15,\"Caf\xE9\",-4.50\n".dup.force_encoding("UTF-8")

    [ malformed, unquoted, quoted ].each do |csv_text|
      error = assert_raises(Entries::ImportBankCsv::Refused) do
        Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
      end

      assert_equal "The file is not a valid UTF-8 CSV.", error.message
    end

    assert_equal 0, account.entries.count
  end
end
