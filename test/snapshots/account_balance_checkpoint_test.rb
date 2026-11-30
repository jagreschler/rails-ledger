require "test_helper"

class AccountBalanceCheckpointTest < ActiveSupport::TestCase
  THRESHOLD = 3

  test "a snapshot is recorded when events since the last snapshot reach the threshold" do
    user = users(:one)
    store, snapshots, checkpoint = checkpoint_for(user)
    stream_id = "checking"
    append_deposit(store, stream_id)
    checkpoint.persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    THRESHOLD.times { append_deposit(store, stream_id) }
    checkpoint.persist_if_due(stream_id)

    assert_equal snapshot_total + 1, snapshot_count(user, stream_id)
    snapshot = snapshots.latest(stream_id: stream_id, stream_type: LedgerEvent::STREAM_ACCOUNT)
    assert_equal store.latest_sequence(stream_id: stream_id, stream_type: LedgerEvent::STREAM_ACCOUNT), snapshot.sequence
  end

  test "a snapshot is recorded when the interval elapses and a newer event exists" do
    user = users(:one)
    store = LedgerEventStore.new(user: user)
    stream_id = "checking"
    append_deposit(store, stream_id)
    AccountBalanceCheckpoint.for_user(user).persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    travel_to(AccountBalanceCheckpoint::SNAPSHOT_INTERVAL.from_now, with_usec: true) do
      append_deposit(store, stream_id)
    end

    assert_equal snapshot_total + 1, snapshot_count(user, stream_id)
  end

  test "one event short of the threshold does not record a snapshot" do
    user = users(:one)
    store, _snapshots, checkpoint = checkpoint_for(user)
    stream_id = "checking"
    append_deposit(store, stream_id)
    checkpoint.persist(stream_id)
    snapshot_total = snapshot_count(user, stream_id)

    (THRESHOLD - 1).times { append_deposit(store, stream_id) }
    checkpoint.persist_if_due(stream_id)

    assert_equal snapshot_total, snapshot_count(user, stream_id)
  end

  private
    def checkpoint_for(user)
      store = LedgerEventStore.new(user: user)
      snapshots = LedgerSnapshotStore.new(user: user)
      projection = AccountBalanceProjection.new(event_store: store, snapshots: snapshots)
      checkpoint = AccountBalanceCheckpoint.new(
        event_store: store,
        snapshots: snapshots,
        projection: projection,
        threshold: THRESHOLD
      )
      [ store, snapshots, checkpoint ]
    end

    def append_deposit(store, stream_id)
      store.append(
        stream_id: stream_id,
        stream_type: LedgerEvent::STREAM_ACCOUNT,
        event_type: LedgerEvent::EVENT_DEPOSITED,
        payload: { amount_cents: 100 }
      )
    end

    def snapshot_count(user, stream_id)
      LedgerSnapshot.where(user: user, stream_id: stream_id, stream_type: LedgerEvent::STREAM_ACCOUNT).count
    end
end
