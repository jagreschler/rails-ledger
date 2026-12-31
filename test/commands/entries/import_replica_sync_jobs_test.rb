require "test_helper"

class Entries::ImportReplicaSyncJobsTest < ActiveJob::TestCase
  test "a five-row import enqueues one replica sync" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    assert_enqueued_jobs 1, only: ReplicaSyncJob do
      Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
    end
  end

  test "adding one entry by hand enqueues a replica sync" do
    account = accounts(:checking)

    assert_enqueued_jobs 1, only: ReplicaSyncJob do
      Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
    end
  end

  test "reversing an entry enqueues a replica sync" do
    account = accounts(:checking)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    assert_enqueued_jobs 1, only: ReplicaSyncJob do
      Entries::ReverseEntry.call(entry: entry, user: account.user)
    end
  end

  test "renaming an account enqueues a replica sync" do
    account = accounts(:checking)

    assert_enqueued_jobs 1, only: ReplicaSyncJob do
      Accounts::RenameAccount.call(account: account, name: "Household")
    end
  end
end
