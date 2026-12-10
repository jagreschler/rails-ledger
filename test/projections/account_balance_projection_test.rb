require "test_helper"

class AccountBalanceProjectionTest < ActiveSupport::TestCase
  class SequenceProbe
    attr_reader :after_sequences

    def initialize(event_store)
      @event_store = event_store
      @after_sequences = []
    end

    def read(stream_id:, stream_type:, after_sequence:)
      @after_sequences << after_sequence
      @event_store.read(stream_id: stream_id, stream_type: stream_type, after_sequence: after_sequence)
    end
  end

  class BlankSnapshotStore
    def latest(stream_id:, stream_type:)
      nil
    end
  end

  test "replaying events rebuilds the balance" do
    event_store = DomainEventStore.new(user: users(:one))
    projection = AccountBalanceProjection.new(event_store: event_store, snapshot_store: BlankSnapshotStore.new)

    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 1000 }
    )
    event_store.append(
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 250 }
    )

    assert_equal 750, projection.balance_cents("checking")
  end

  test "a snapshot matches a full replay and only later events are applied" do
    event_store = DomainEventStore.new(user: users(:one))
    snapshot_store = DomainSnapshotStore.new(user: users(:one))
    stream_id = "checking"
    projection = AccountBalanceProjection.new(event_store: event_store, snapshot_store: snapshot_store)

    event_store.append(
      stream_id: stream_id,
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 1000 }
    )
    event_store.append(
      stream_id: stream_id,
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 250 }
    )
    checkpoint = AccountBalanceCheckpoint.new(
      event_store: event_store,
      snapshot_store: snapshot_store,
      projection: projection
    )
    checkpoint.persist(stream_id)
    event_store.append(
      stream_id: stream_id,
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 100 }
    )

    probe = SequenceProbe.new(event_store)
    with_snapshot = AccountBalanceProjection.new(event_store: probe, snapshot_store: snapshot_store)
    without_snapshot = AccountBalanceProjection.new(event_store: event_store, snapshot_store: BlankSnapshotStore.new)

    assert_equal 850, without_snapshot.balance_cents(stream_id)
    assert_equal 850, with_snapshot.balance_cents(stream_id)
    assert_equal [ 2 ], probe.after_sequences
  end
end
