class DomainEventFeed
  def initialize(user:, after: nil, event_type: nil, stream_type: nil)
    @user = user
    @after = after
    @event_type = event_type
    @stream_type = stream_type
  end

  def records
    scope = events_for_user
    scope = scope.where("created_at > ?", parsed_after) if parsed_after.present?
    scope = scope.where(event_type: @event_type) if @event_type.present?
    scope = scope.where(stream_type: @stream_type) if @stream_type.present?
    scope
  end

  private
    def events_for_user
      owned_events = DomainEvent.where(user: @user)
      creation_events = DomainEvent.where(
        user_id: nil,
        stream_type: DomainEvent::STREAM_USER,
        stream_id: @user.stream_id
      )
      owned_events.or(creation_events).order(:created_at, :id)
    end

    def parsed_after
      if @after.blank?
        return nil
      end

      Time.zone.parse(@after.to_s)
    end
end
