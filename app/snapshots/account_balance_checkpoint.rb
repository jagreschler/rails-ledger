class AccountBalanceCheckpoint
  def initialize(event_store:, snapshot_store:, projection:)
    @event_store = event_store
    @snapshot_store = snapshot_store
    @projection = projection
  end

  def persist(stream_id)
    @snapshot_store.persist(
      stream_id: stream_id,
      stream_type: DomainEvent::STREAM_ACCOUNT,
      balance_cents: @projection.balance_cents(stream_id),
      sequence: @event_store.latest_sequence(stream_id: stream_id, stream_type: DomainEvent::STREAM_ACCOUNT)
    )
  end
end
