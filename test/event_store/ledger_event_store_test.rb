require "test_helper"

class LedgerEventStoreTest < ActiveSupport::TestCase
  test "each stream gets its own sequence and can be read after a position" do
    store = LedgerEventStore.new(user: users(:one))

    store.append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )
    store.append(
      stream_id: "savings",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 5 }
    )
    store.append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 3 }
    )

    checking = store.read(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      after_sequence: 1
    )

    assert_equal [ 2 ], checking.map(&:sequence)
  end
end
