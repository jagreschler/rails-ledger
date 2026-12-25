require "test_helper"

class ImportReplicationTest < ActiveSupport::TestCase
  test "replaying new events copies the import onto the replica" do
    account = accounts(:checking)
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)

    Replication::ReplayNewEvents.call(name: "read_replica")

    replica_import = ReplicaImport.find(import.id)
    assert_equal import.account_id, replica_import.account_id
    assert_equal import.filename, replica_import.filename
    assert_equal import.created_entries_count, replica_import.created_entries_count
    assert_equal import.imported_at, replica_import.imported_at
  end

  test "a second replay does not duplicate the replica import" do
    account = accounts(:checking)
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)
    Replication::ReplayNewEvents.call(name: "read_replica")

    assert_no_difference -> { ReplicaImport.count } do
      Replication::ReplayNewEvents.call(name: "read_replica")
    end

    replica_imports = ReplicaImport.where(stream_id: import.stream_id)
    assert_equal 1, replica_imports.count
  end

  test "replay all rebuilds a drifted replica import" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "import-replay@example.com", password: "password")
    account = Accounts::CreateAccount.call(user: user, name: "Checking")
    csv_file = file_fixture("bank_export.csv")
    csv_text = csv_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    import = Import.find_by!(account_id: account.id)
    Replication::ReplayAllEvents.call(name: "full_replay_imports")
    replica_import = ReplicaImport.find(import.id)
    replica_import.update_columns(filename: "stale.csv")

    Replication::ReplayAllEvents.call(name: "full_replay_imports")

    assert_equal [], Replication::VerifyReplication.call
    rebuilt_import = ReplicaImport.find(import.id)
    assert_equal import.filename, rebuilt_import.filename
  end

  test "verify reports a changed, missing, and extra replica import" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "import-verify@example.com", password: "password")
    account = Accounts::CreateAccount.call(user: user, name: "Checking")
    changed_import = Imports::CreateImport.call(account: account, filename: "changed.csv", created_entries_count: 1)
    missing_import = Imports::CreateImport.call(account: account, filename: "missing.csv", created_entries_count: 2)
    Replication::ReplayAllEvents.call(name: "full_replay_import_verify")
    replica_changed_import = ReplicaImport.find(changed_import.id)
    replica_changed_import.update_columns(filename: "edited.csv")
    replica_missing_import = ReplicaImport.find(missing_import.id)
    replica_missing_import.delete
    extra_import = ReplicaImport.create!(
      id: 9_000_701,
      account_id: account.id,
      stream_id: "only-replica-import",
      filename: "only.csv",
      created_entries_count: 0,
      imported_at: Time.current
    )

    mismatches = Replication::VerifyReplication.call

    assert_includes mismatches, "Import #{changed_import.id} filename: primary is #{changed_import.filename.inspect}, replica is #{replica_changed_import.filename.inspect}"
    assert_includes mismatches, "Import #{missing_import.id} is missing on the replica"
    assert_includes mismatches, "Replica Import #{extra_import.id} is not on the primary"
  end
end
