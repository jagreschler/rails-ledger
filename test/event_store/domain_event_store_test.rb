require "test_helper"

class DomainEventStoreTest < ActiveSupport::TestCase
  test "each stream gets its own sequence and can be read after a position" do
    event_store = DomainEventStore.new(user: users(:one))

    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )
    event_store.append(
      stream_id: "savings",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 5 }
    )
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 3 }
    )

    checking = event_store.read(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      after_sequence: 1
    )

    assert_equal [ 2 ], checking.map(&:sequence)
  end
end
