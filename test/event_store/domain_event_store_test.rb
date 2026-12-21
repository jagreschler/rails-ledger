require "test_helper"

class DomainEventStoreTest < ActiveSupport::TestCase
  test "each stream gets its own sequence and can be read after a position" do
    event_store = DomainEventStore.new(user: users(:one))

    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: { "name" => "Checking" }
    )
    event_store.append(
      stream_id: "savings",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: { "name" => "Savings" }
    )
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_RENAMED,
      payload: { "name" => "Household" }
    )

    checking = event_store.read(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      after_sequence: 1
    )

    assert_equal [ 2 ], checking.map(&:sequence)
  end

  test "an event with no user is stored with a null user id" do
    event_store = DomainEventStore.new(user: nil)
    domain_event = event_store.append(
      stream_id: "company",
      stream_type: "company",
      event_type: "company.opened",
      payload: { "name" => "Rails Ledger" }
    )

    assert_nil domain_event.reload.user_id
  end
end
