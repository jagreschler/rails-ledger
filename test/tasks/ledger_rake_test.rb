require "test_helper"

class LedgerRakeTest < ActiveSupport::TestCase
  setup do
    if Rake::Task.task_defined?("ledger:snapshot") == false
      Rails.application.load_tasks
    end
  end

  test "the snapshot task stores the replayed balance" do
    user = users(:one)
    DomainEventStore.new(user: user).append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 1000 }
    )

    Rake::Task["ledger:snapshot"].reenable
    Rake::Task["ledger:snapshot"].invoke(user.id.to_s, "checking")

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

    output = capture_io do
      Rake::Task["ledger:balance"].reenable
      Rake::Task["ledger:balance"].invoke(user.id.to_s, "checking")
    end

    assert_equal "250\n", output.first
  end
end
