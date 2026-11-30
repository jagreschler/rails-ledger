class LedgerEventStore
  def append(stream_id:, stream_type:, event_type:, payload:)
    LedgerEvent.transaction do
      current = LedgerEvent.where(stream_id: stream_id, stream_type: stream_type).maximum(:sequence) || 0
      LedgerEvent.create!(
        stream_id: stream_id,
        stream_type: stream_type,
        event_type: event_type,
        payload: payload,
        sequence: current + 1
      )
    end
  end

  def read(stream_id:, stream_type:, after_sequence: 0)
    LedgerEvent.where(stream_id: stream_id, stream_type: stream_type)
      .where("sequence > ?", after_sequence)
      .order(:sequence)
  end

  def latest_sequence(stream_id:, stream_type:)
    LedgerEvent.where(stream_id: stream_id, stream_type: stream_type).maximum(:sequence) || 0
  end
end
