class DomainSnapshotStore
  def initialize(user:)
    @user = user
  end

  def latest(stream_id:, stream_type:)
    DomainSnapshot.where(user: @user, stream_id: stream_id, stream_type: stream_type).order(sequence: :desc).first
  end

  def persist(stream_id:, stream_type:, balance_cents:, sequence:)
    snapshot = DomainSnapshot.find_by(user: @user, stream_id: stream_id, stream_type: stream_type, sequence: sequence)
    if snapshot.present?
      return snapshot
    end

    DomainSnapshot.create!(
      user: @user,
      stream_id: stream_id,
      stream_type: stream_type,
      balance_cents: balance_cents,
      sequence: sequence
    )
  end
end
