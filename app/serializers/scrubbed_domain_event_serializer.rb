class ScrubbedDomainEventSerializer
  FAKE_PASSWORD_DIGEST = "$2a$12$ZvBc5TSj4Ct3x6PrPTwjB.xeM5vfYbQ7Tuvs3c/AlZTGEFKhwKgTC".freeze
  FAKE_FILENAME = "import.csv".freeze

  def initialize(domain_event)
    @domain_event = domain_event
  end

  def scrub_payload
    original_payload = @domain_event.payload
    if original_payload.blank?
      return {}
    end

    payload = original_payload.deep_dup
    if payload.key?("email_address")
      payload["email_address"] = build_fake_email_address
    end
    if payload.key?("password_digest")
      payload["password_digest"] = FAKE_PASSWORD_DIGEST
    end
    if payload.key?("filename")
      payload["filename"] = FAKE_FILENAME
    end
    payload
  end

  def serialize
    {
      id: @domain_event.id,
      stream_id: @domain_event.stream_id,
      stream_type: @domain_event.stream_type,
      event_type: @domain_event.event_type,
      payload: scrub_payload,
      created_at: @domain_event.created_at
    }
  end

  private
    def build_fake_email_address
      "user-#{user_key}@example.com"
    end

    def user_key
      if @domain_event.stream_type == DomainEvent::STREAM_USER
        if @domain_event.user_id.present?
          return @domain_event.user_id
        end

        payload_id = @domain_event.payload["id"]
        if payload_id.present?
          return payload_id
        end
      end

      if @domain_event.user_id.present?
        return @domain_event.user_id
      end

      @domain_event.stream_id
    end
end
