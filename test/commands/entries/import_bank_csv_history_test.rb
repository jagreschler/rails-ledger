require "test_helper"

class Entries::ImportBankCsvHistoryTest < ActiveSupport::TestCase
  test "a first import records the file name, count and time" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    imported_at = Time.zone.parse("2026-12-24 15:04:05")

    travel_to imported_at do
      Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    end

    import = Import.find_by!(account_id: account.id)
    assert_equal "bank_export.csv", import.filename
    assert_equal 5, import.created_entries_count
    assert_equal imported_at, import.imported_at
    event = DomainEvent.find_by!(stream_id: import.stream_id)
    assert_equal DomainEvent::EVENT_BANK_CSV_IMPORTED, event.event_type
    assert_equal DomainEvent::STREAM_BANK_CSV, event.stream_type
    assert_equal "bank_export.csv", event.payload["filename"]
    assert_equal 5, event.payload["created_entries_count"]
  end

  test "a second import of the same file records a row with 0" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")

    imports = Import.where(account_id: account.id).order(:id)
    assert_equal 2, imports.count
    second_import = imports.last
    assert_equal 0, second_import.created_entries_count
    assert_equal "bank_export.csv", second_import.filename
  end

  test "a refused file records nothing" do
    account = accounts(:checking)
    csv_text = <<~CSV
      Date,Description,Amount
      not-a-date,Paycheck,10.00
    CSV

    assert_raises(Entries::ImportBankCsv::Refused) do
      Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bad.csv")
    end

    assert_equal 0, Import.where(account_id: account.id).count
    assert_equal 0, DomainEvent.where(event_type: DomainEvent::EVENT_BANK_CSV_IMPORTED).count
    assert_equal 0, account.entries.count
  end

  test "the event rebuilds the row when the row is gone" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)
    import_id = import.id
    imported_at = import.imported_at
    stream_id = import.stream_id
    import.delete

    event = DomainEvent.find_by!(stream_id: stream_id, event_type: DomainEvent::EVENT_BANK_CSV_IMPORTED)
    projection = ImportProjection.new
    projection.apply(event)
    projection.apply(event)

    rebuilt_import = Import.find_by!(stream_id: stream_id)
    assert_equal import_id, rebuilt_import.id
    assert_equal imported_at, rebuilt_import.imported_at
    assert_equal "bank_export.csv", rebuilt_import.filename
    assert_equal 5, rebuilt_import.created_entries_count
    assert_equal account.id, rebuilt_import.account_id
    assert_equal 1, Import.where(stream_id: stream_id).count
  end

  test "destroying an account also destroys its imports" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)
    import_id = import.id

    account.destroy!

    assert_nil Account.find_by(id: account.id)
    assert_nil Import.find_by(id: import_id)
  end

  test "an error while recording the import rolls back the entries" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    assert_raises(ActiveRecord::RecordInvalid) do
      Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: nil)
    end

    assert_equal 0, account.entries.count
    assert_equal 0, Import.where(account_id: account.id).count
    assert_equal 0, DomainEvent.where(event_type: DomainEvent::EVENT_BANK_CSV_IMPORTED).count
  end
end
