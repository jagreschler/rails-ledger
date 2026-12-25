require "test_helper"

class Imports::CreateImportTest < ActiveSupport::TestCase
  test "creating an import saves the row, appends the event and returns the import" do
    account = accounts(:checking)
    imported_at = Time.zone.parse("2026-12-24 15:04:05")
    import = nil

    travel_to imported_at do
      import = Imports::CreateImport.call(
        account: account,
        filename: "bank_export.csv",
        created_entries_count: 5
      )
    end

    assert_equal "bank_export.csv", import.filename
    assert_equal 5, import.created_entries_count
    assert_equal imported_at, import.imported_at
    assert_equal account.id, import.account_id
    saved_import = Import.find(import.id)
    assert_equal import.stream_id, saved_import.stream_id
    event = DomainEvent.find_by!(stream_id: import.stream_id)
    assert_equal DomainEvent::EVENT_BANK_CSV_IMPORTED, event.event_type
    assert_equal DomainEvent::STREAM_BANK_CSV, event.stream_type
    assert_equal import.id, event.payload["id"]
    assert_equal account.id, event.payload["account_id"]
    assert_equal "bank_export.csv", event.payload["filename"]
    assert_equal 5, event.payload["created_entries_count"]
    assert_equal imported_at, Time.zone.parse(event.payload["imported_at"])
  end
end
