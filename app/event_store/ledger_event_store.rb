class LedgerEventStore
  EVENT_PUBLICATION = "ledger_event.published"

  def initialize(user:)
    @user = user
  end

  def append(stream_id:, stream_type:, event_type:, payload:)
    ledger_event = LedgerEvent.transaction do
      LedgerEvent.create!(
        user: @user,
        stream_id: stream_id,
        stream_type: stream_type,
        event_type: event_type,
        payload: payload,
        sequence: latest_sequence(stream_id: stream_id, stream_type: stream_type) + 1
      )
    end

    ActiveSupport::Notifications.instrument(EVENT_PUBLICATION, ledger_event: ledger_event)
    ledger_event
  end

  def read(stream_id:, stream_type:, after_sequence: 0)
    events_for(stream_id, stream_type).where("sequence > ?", after_sequence).order(:sequence)
  end

  def latest_sequence(stream_id:, stream_type:)
    events_for(stream_id, stream_type).maximum(:sequence) || 0
  end

  private
    def events_for(stream_id, stream_type)
      LedgerEvent.where(user: @user, stream_id: stream_id, stream_type: stream_type)
    end
end
