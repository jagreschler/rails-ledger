require "test_helper"
require "rake"

class LedgerRakeTest < ActiveSupport::TestCase
  setup do
    if Rake::Task.task_defined?("ledger:snapshot") == false
      Rails.application.load_tasks
    end
  end

  test "the snapshot task stores the replayed balance" do
    user = users(:one)
    event_store = DomainEventStore.new(user: user)
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 1000 }
    )

    snapshot_task = Rake::Task["ledger:snapshot"]
    assert_equal [ :user_id, :account_stream_id ], snapshot_task.arg_names
    snapshot_task.reenable
    snapshot_task.invoke(user.id.to_s, "checking")

    snapshot = DomainSnapshot.find_by!(user: user, stream_id: "checking")
    assert_equal 1000, snapshot.balance_cents
    assert_equal 1, snapshot.sequence
  end

  test "the balance task prints the rebuilt balance" do
    user = users(:one)
    event_store = DomainEventStore.new(user: user)
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 400 }
    )
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 150 }
    )

    balance_task = Rake::Task["ledger:balance"]
    assert_equal [ :user_id, :account_stream_id ], balance_task.arg_names

    output = capture_io do
      balance_task.reenable
      balance_task.invoke(user.id.to_s, "checking")
    end

    assert_equal "250\n", output.first
  end
end
