require "test_helper"

class ImportProjectionTest < ActiveSupport::TestCase
  test "import.created builds the import row and another stream does not" do
    account = accounts(:checking)
    imported_at = Time.zone.parse("2026-12-24 15:04:05")
    domain_event = DomainEvent.new(
      stream_id: "import-stream",
      stream_type: DomainEvent::STREAM_IMPORT,
      event_type: DomainEvent::EVENT_IMPORT_CREATED,
      payload: {
        "id" => 9_000_201,
        "account_id" => account.id,
        "filename" => "bank_export.csv",
        "created_entries_count" => 5,
        "imported_at" => imported_at.iso8601
      }
    )
    other_event = DomainEvent.new(
      stream_id: "entry-stream",
      stream_type: DomainEvent::STREAM_ENTRY,
      event_type: DomainEvent::EVENT_ENTRY_CREATED,
      payload: {}
    )

    projection = ImportProjection.new
    import = projection.apply(domain_event)

    assert_equal 9_000_201, import.id
    assert_equal "import-stream", import.stream_id
    assert_equal account.id, import.account_id
    assert_equal "bank_export.csv", import.filename
    assert_equal 5, import.created_entries_count
    assert_equal imported_at, import.imported_at

    assert_no_difference -> { Import.count } do
      other_projection = ImportProjection.new
      other_projection.apply(other_event)
    end
  end

  test "applying the same import.created twice keeps one row" do
    account = accounts(:checking)
    imported_at = Time.zone.parse("2026-12-24 15:04:05")
    domain_event = DomainEvent.new(
      stream_id: "repeat-import-stream",
      stream_type: DomainEvent::STREAM_IMPORT,
      event_type: DomainEvent::EVENT_IMPORT_CREATED,
      payload: {
        "id" => 9_000_202,
        "account_id" => account.id,
        "filename" => "bank_export.csv",
        "created_entries_count" => 0,
        "imported_at" => imported_at.iso8601
      }
    )

    projection = ImportProjection.new
    projection.apply(domain_event)
    projection.apply(domain_event)

    imports = Import.where(stream_id: "repeat-import-stream")
    assert_equal 1, imports.count
  end
end
