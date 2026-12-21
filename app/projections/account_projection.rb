class AccountProjection
  HANDLERS = {
    DomainEvent::EVENT_ACCOUNT_CREATED => :apply_created,
    DomainEvent::EVENT_ACCOUNT_RENAMED => :apply_renamed,
    DomainEvent::EVENT_ACCOUNT_CLOSED => :apply_closed
  }.freeze

  def self.handled_event_types
    HANDLERS.keys
  end

  def initialize(record: Account)
    @record = record
  end

  def apply(domain_event)
    if domain_event.stream_type == DomainEvent::STREAM_ACCOUNT
      apply_account_event(domain_event)
    end
  end

  private
    def apply_account_event(domain_event)
      handler = HANDLERS.fetch(domain_event.event_type, :ignore_event)
      send(handler, domain_event)
    end

    def ignore_event(_domain_event)
    end

    def apply_created(domain_event)
      account = @record.find_by(stream_id: domain_event.stream_id)
      if account.nil?
        account = @record.new
        account.stream_id = domain_event.stream_id
        account.id = domain_event.payload["id"]
        account.user_id = domain_event.payload["user_id"]
        account.name = domain_event.payload["name"]
        account.save!(validate: false)
      end
      account
    end

    def apply_renamed(domain_event)
      account = @record.find_by!(stream_id: domain_event.stream_id)
      account.name = domain_event.payload["name"]
      account.save!(validate: false)
      account
    end

    def apply_closed(domain_event)
      account = @record.find_by!(stream_id: domain_event.stream_id)
      account.closed_at = domain_event.payload["closed_at"]
      account.save!(validate: false)
      account
    end
end
