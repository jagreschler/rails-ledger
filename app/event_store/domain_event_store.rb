class DomainEventStore
  EVENT_PUBLICATION = "domain_event.published"

  def initialize(user:)
    @user = user
  end

  def append(stream_id:, stream_type:, event_type:, payload:)
    domain_event = DomainEvent.transaction do
      DomainEvent.create!(
        user: @user,
        stream_id: stream_id,
        stream_type: stream_type,
        event_type: event_type,
        payload: payload,
        sequence: latest_sequence(stream_id: stream_id, stream_type: stream_type) + 1
      )
    end

    ActiveSupport::Notifications.instrument(EVENT_PUBLICATION, domain_event: domain_event)
    domain_event
  end

  def read(stream_id:, stream_type:, after_sequence: 0)
    events_for(stream_id, stream_type).where("sequence > ?", after_sequence).order(:sequence)
  end

  def latest_sequence(stream_id:, stream_type:)
    events_for(stream_id, stream_type).maximum(:sequence) || 0
  end

  private
    def events_for(stream_id, stream_type)
      DomainEvent.where(user: @user, stream_id: stream_id, stream_type: stream_type)
    end
end
