class LedgerEventFeed
  def initialize(user:, after: nil, event_type: nil, stream_type: nil)
    @user = user
    @after = after
    @event_type = event_type
    @stream_type = stream_type
  end

  def records
    scope = LedgerEvent.where(user: @user).order(:created_at, :id)
    scope = scope.where("created_at > ?", parsed_after) if parsed_after.present?
    scope = scope.where(event_type: @event_type) if @event_type.present?
    scope = scope.where(stream_type: @stream_type) if @stream_type.present?
    scope
  end

  private
    def parsed_after
      if @after.blank?
        return nil
      end

      Time.zone.parse(@after.to_s)
    end
end
