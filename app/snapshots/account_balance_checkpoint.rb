class AccountBalanceCheckpoint
  SNAPSHOT_BATCH_SIZE = 500
  SNAPSHOT_INTERVAL = 1.hour

  def self.for_user(user)
    event_store = LedgerEventStore.new(user: user)
    snapshots = LedgerSnapshotStore.new(user: user)
    projection = AccountBalanceProjection.new(event_store: event_store, snapshots: snapshots)
    new(event_store: event_store, snapshots: snapshots, projection: projection)
  end

  def initialize(event_store:, snapshots:, projection:, threshold: SNAPSHOT_BATCH_SIZE, interval: SNAPSHOT_INTERVAL)
    @event_store = event_store
    @snapshots = snapshots
    @projection = projection
    @threshold = threshold
    @interval = interval
  end

  def persist(stream_id)
    @snapshots.persist(
      stream_id: stream_id,
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      balance_cents: @projection.balance_cents(stream_id),
      sequence: @event_store.latest_sequence(stream_id: stream_id, stream_type: LedgerEvent::STREAM_ACCOUNT)
    )
  end

  def persist_if_due(stream_id)
    stream_type = LedgerEvent::STREAM_ACCOUNT
    event_sequence = @event_store.latest_sequence(stream_id: stream_id, stream_type: stream_type)
    snapshot = @snapshots.latest(stream_id: stream_id, stream_type: stream_type)
    if snapshot.nil?
      snapshot_sequence = 0
    else
      snapshot_sequence = snapshot.sequence
    end
    sequence_gap = event_sequence - snapshot_sequence

    if sequence_gap >= @threshold
      persist(stream_id)
    elsif snapshot.present? && sequence_gap >= 1 && snapshot.created_at <= Time.current - @interval
      persist(stream_id)
    end
  end
end
