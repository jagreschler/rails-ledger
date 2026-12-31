require "test_helper"

class Entries::ImportRefreshJobsTest < ActiveJob::TestCase
  test "a five-row import enqueues one page refresh and one replica sync" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read

    assert_enqueued_jobs 1, only: AccountPageRefreshJob do
      assert_enqueued_jobs 1, only: ReplicaSyncJob do
        Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "bank_export.csv")
      end
    end
  end

  test "a manually added entry still enqueues one page refresh and one replica sync" do
    account = accounts(:checking)

    assert_enqueued_jobs 1, only: AccountPageRefreshJob do
      assert_enqueued_jobs 1, only: ReplicaSyncJob do
        Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
      end
    end
  end
end
