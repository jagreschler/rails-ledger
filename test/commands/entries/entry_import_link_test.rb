require "test_helper"

class EntryImportLinkTest < ActiveSupport::TestCase
  test "imported entries and their created events carry the import stream id" do
    account = accounts(:checking)
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    created_entries = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)

    created_entries.each do |entry|
      assert_equal import.stream_id, entry.import_stream_id
      created_event = DomainEvent.find_by!(stream_id: entry.stream_id, event_type: DomainEvent::EVENT_ENTRY_CREATED)
      assert_equal import.stream_id, created_event.payload["import_stream_id"]
    end
  end

  test "an entry added by hand has no import stream id" do
    account = accounts(:checking)

    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    assert_nil entry.import_stream_id
    created_event = DomainEvent.find_by!(stream_id: entry.stream_id, event_type: DomainEvent::EVENT_ENTRY_CREATED)
    assert_nil created_event.payload["import_stream_id"]
  end

  test "replaying copies import stream id and verify reports a changed replica value" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "import-link@example.com", password: "password")
    account = Accounts::CreateAccount.call(user: user, name: "Checking")
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    created_entries = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    first_entry = created_entries.first
    Replication::ReplayAllEvents.call(name: "full_replay_import_link")
    replica_entry = ReplicaEntry.find(first_entry.id)

    assert_equal first_entry.import_stream_id, replica_entry.import_stream_id

    replica_entry.update_columns(import_stream_id: "changed-import")
    mismatches = Replication::VerifyReplication.call
    mismatch = "Entry #{first_entry.id} import_stream_id: primary is #{first_entry.import_stream_id.inspect}, replica is #{replica_entry.import_stream_id.inspect}"
    assert_includes mismatches, mismatch
  end

  test "a second import that adds nothing leaves the first entries on the first import" do
    account = accounts(:checking)
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    first_created = Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    first_import = Import.find_by!(account_id: account.id)
    first_stream_id = first_import.stream_id

    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")

    first_created.each do |entry|
      reloaded_entry = entry.reload
      assert_equal first_stream_id, reloaded_entry.import_stream_id
    end
  end
end
