require "test_helper"

class AccountBalanceCheckpointTest < ActiveSupport::TestCase
  THRESHOLD = 3

  test "a snapshot is recorded when events since the last snapshot reach the threshold" do
    user = users(:one)
    event_store = DomainEventStore.new(user: user)
    snapshot_store = DomainSnapshotStore.new(user: user)
    checkpoint = checkpoint_for(user)
    stream_id = "checking"
    append_deposit(event_store, stream_id)
    checkpoint.persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    THRESHOLD.times { append_deposit(event_store, stream_id) }
    checkpoint.persist_if_due(stream_id)

    assert_equal snapshot_total + 1, snapshot_count(user, stream_id)
    snapshot = snapshot_store.latest(stream_id: stream_id, stream_type: DomainEvent::STREAM_ACCOUNT)
    assert_equal event_store.latest_sequence(stream_id: stream_id, stream_type: DomainEvent::STREAM_ACCOUNT), snapshot.sequence
  end

  test "a snapshot is recorded when the interval elapses and a newer event exists" do
    user = users(:one)
    event_store = DomainEventStore.new(user: user)
    checkpoint = AccountBalanceCheckpoint.for_user(user)
    stream_id = "checking"
    append_deposit(event_store, stream_id)
    checkpoint.persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    travel_to(AccountBalanceCheckpoint::SNAPSHOT_INTERVAL.from_now, with_usec: true) do
      append_deposit(event_store, stream_id)
    end

    assert_equal snapshot_total + 1, snapshot_count(user, stream_id)
  end

  test "one event short of the threshold does not record a snapshot" do
    user = users(:one)
    event_store = DomainEventStore.new(user: user)
    checkpoint = checkpoint_for(user)
    stream_id = "checking"
    append_deposit(event_store, stream_id)
    checkpoint.persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    (THRESHOLD - 1).times { append_deposit(event_store, stream_id) }
    checkpoint.persist_if_due(stream_id)

    assert_equal snapshot_total, snapshot_count(user, stream_id)
  end

  private
    def checkpoint_for(user)
      event_store = DomainEventStore.new(user: user)
      snapshot_store = DomainSnapshotStore.new(user: user)
      projection = AccountBalanceProjection.new(event_store: event_store, snapshot_store: snapshot_store)
      AccountBalanceCheckpoint.new(
        event_store: event_store,
        snapshot_store: snapshot_store,
        projection: projection,
        threshold: THRESHOLD
      )
    end

    def append_deposit(event_store, stream_id)
      event_store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ACCOUNT,
        event_type: DomainEvent::EVENT_DEPOSITED,
        payload: { amount_cents: 100 }
      )
    end

    def snapshot_count(user, stream_id)
      DomainSnapshot.where(user: user, stream_id: stream_id, stream_type: DomainEvent::STREAM_ACCOUNT).count
    end
end
