class EntryProjection
  HANDLERS = {
    DomainEvent::EVENT_ENTRY_CREATED => :apply_created,
    DomainEvent::EVENT_ENTRY_REVERSED => :apply_reversed
  }.freeze

  def self.handled_event_types
    HANDLERS.keys
  end

  def initialize(record: Entry)
    @record = record
  end

  def apply(domain_event)
    if domain_event.stream_type == DomainEvent::STREAM_ENTRY
      apply_entry_event(domain_event)
    end
  end

  private
    def apply_entry_event(domain_event)
      handler = HANDLERS.fetch(domain_event.event_type, :ignore_event)
      send(handler, domain_event)
    end

    def ignore_event(_domain_event)
    end

    def apply_created(domain_event)
      entry = @record.find_by(stream_id: domain_event.stream_id)
      if entry.nil?
        entry = @record.new
        entry.stream_id = domain_event.stream_id
        entry.id = domain_event.payload["id"]
        entry.account_id = domain_event.payload["account_id"]
        entry.description = domain_event.payload["description"]
        entry.amount_cents = domain_event.payload["amount_cents"]
        occurred_on = domain_event.payload["occurred_on"]
        if occurred_on.present?
          entry.occurred_on = occurred_on
        end
        entry.save!(validate: false)
      end
      entry
    end

    def apply_reversed(domain_event)
      reversal = reversal_row(domain_event)
      original = @record.find_by!(stream_id: domain_event.payload["reversal_of_stream_id"])
      original.reversal_initiated_at = domain_event.payload["reversal_initiated_at"]
      original.save!(validate: false)
      reversal
    end

    def reversal_row(domain_event)
      reversal = @record.find_by(stream_id: domain_event.stream_id)
      if reversal.nil?
        reversal = @record.new
        reversal.stream_id = domain_event.stream_id
        reversal.id = domain_event.payload["id"]
        reversal.account_id = domain_event.payload["account_id"]
        reversal.description = domain_event.payload["description"]
        reversal.amount_cents = domain_event.payload["amount_cents"]
      end
      reversal.reversal_of_stream_id = domain_event.payload["reversal_of_stream_id"]
      reversal.reversal_initiated_at = domain_event.payload["reversal_initiated_at"]
      reversal.save!(validate: false)
      reversal
    end
end
