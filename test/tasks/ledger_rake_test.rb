require "test_helper"
require "rake"

class LedgerRakeTest < ActiveSupport::TestCase
  setup do
    if Rake::Task.task_defined?("ledger:snapshot") == false
      Rails.application.load_tasks
    end
  end

  test "the snapshot task stores the account balance" do
    user = users(:one)
    account = Accounts::CreateAccount.call(user: user, name: "Checking")
    Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "10.00")

    snapshot_task = Rake::Task["ledger:snapshot"]
    assert_equal [ :user_id, :account_stream_id ], snapshot_task.arg_names
    snapshot_task.reenable
    snapshot_task.invoke(user.id.to_s, account.stream_id)

    snapshot = DomainSnapshot.find_by!(user: user, stream_id: account.stream_id)
    assert_equal 1000, snapshot.balance_cents
    assert_equal 1, snapshot.sequence
  end
end
