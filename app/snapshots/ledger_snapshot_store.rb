class LedgerSnapshotStore
  def latest(stream_id:, stream_type:)
    LedgerSnapshot.where(stream_id: stream_id, stream_type: stream_type).order(sequence: :desc).first
  end

  def record(stream_id:, stream_type:, balance_cents:, sequence:)
    existing = LedgerSnapshot.find_by(stream_id: stream_id, stream_type: stream_type, sequence: sequence)
    if existing.present?
      return existing
    end

    LedgerSnapshot.create!(
      stream_id: stream_id,
      stream_type: stream_type,
      balance_cents: balance_cents,
      sequence: sequence
    )
  end
end
