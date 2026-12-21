class UserProjection
  HANDLERS = {
    DomainEvent::EVENT_USER_CREATED => :apply_created,
    DomainEvent::EVENT_USER_EMAIL_CHANGED => :apply_email_changed,
    DomainEvent::EVENT_USER_PASSWORD_CHANGED => :apply_password_changed
  }.freeze

  def self.handled_event_types
    HANDLERS.keys
  end

  def initialize(record: User)
    @record = record
  end

  def apply(domain_event)
    if domain_event.stream_type == DomainEvent::STREAM_USER
      apply_user_event(domain_event)
    end
  end

  private
    def apply_user_event(domain_event)
      handler = HANDLERS.fetch(domain_event.event_type, :ignore_event)
      send(handler, domain_event)
    end

    def ignore_event(_domain_event)
    end

    def apply_created(domain_event)
      user = @record.find_by(stream_id: domain_event.stream_id)
      if user.nil?
        user = @record.new
        user.stream_id = domain_event.stream_id
        user.id = domain_event.payload["id"]
        user.email_address = domain_event.payload["email_address"]
        user.password_digest = domain_event.payload["password_digest"]
        user.save!(validate: false)
      end
      user
    end

    def apply_email_changed(domain_event)
      user = @record.find_by!(stream_id: domain_event.stream_id)
      user.email_address = domain_event.payload["email_address"]
      user.save!(validate: false)
      user
    end

    def apply_password_changed(domain_event)
      user = @record.find_by!(stream_id: domain_event.stream_id)
      user.password_digest = domain_event.payload["password_digest"]
      user.save!(validate: false)
      user
    end
end
