class AccountBalanceCheckpoint
  def initialize(event_store:, snapshots:, projection:)
    @event_store = event_store
    @snapshots = snapshots
    @projection = projection
  end

  def persist(stream_id)
    @snapshots.persist(
      stream_id: stream_id,
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      balance_cents: @projection.balance_cents(stream_id),
      sequence: @event_store.latest_sequence(stream_id: stream_id, stream_type: LedgerEvent::STREAM_ACCOUNT)
    )
  end
end
