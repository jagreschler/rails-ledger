class AccountBalanceProjection
  def initialize(event_store:, snapshot_store:)
    @event_store = event_store
    @snapshot_store = snapshot_store
  end

  def balance_cents(stream_id)
    snapshot = @snapshot_store.latest(stream_id: stream_id, stream_type: DomainEvent::STREAM_ACCOUNT)
    events = @event_store.read(
      stream_id: stream_id,
      stream_type: DomainEvent::STREAM_ACCOUNT,
      after_sequence: sequence_for(snapshot)
    )
    events.reduce(balance_for(snapshot)) { |balance, event| apply_event(balance, event) }
  end

  private
    def balance_for(snapshot)
      if snapshot.nil?
        0
      else
        snapshot.balance_cents
      end
    end

    def sequence_for(snapshot)
      if snapshot.nil?
        0
      else
        snapshot.sequence
      end
    end

    def apply_event(balance_cents, event)
      amount_cents = event.payload["amount_cents"].to_i
      if event.event_type == DomainEvent::EVENT_DEPOSITED
        balance_cents + amount_cents
      elsif event.event_type == DomainEvent::EVENT_WITHDRAWN
        balance_cents - amount_cents
      else
        balance_cents
      end
    end
end
