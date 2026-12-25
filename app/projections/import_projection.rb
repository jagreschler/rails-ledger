class ImportProjection
  HANDLERS = {
    DomainEvent::EVENT_BANK_CSV_IMPORTED => :apply_imported
  }.freeze

  def self.handled_event_types
    HANDLERS.keys
  end

  def initialize(record: Import)
    @record = record
  end

  def apply(domain_event)
    if domain_event.stream_type == DomainEvent::STREAM_BANK_CSV
      apply_import_event(domain_event)
    end
  end

  private
    def apply_import_event(domain_event)
      handler = HANDLERS.fetch(domain_event.event_type, :ignore_event)
      send(handler, domain_event)
    end

    def ignore_event(_domain_event)
    end

    def apply_imported(domain_event)
      import = @record.find_by(stream_id: domain_event.stream_id)
      if import.nil?
        import = @record.new
        import.stream_id = domain_event.stream_id
        import.id = domain_event.payload["id"]
        import.account_id = domain_event.payload["account_id"]
        import.filename = domain_event.payload["filename"]
        import.created_entries_count = domain_event.payload["created_entries_count"]
        imported_at_text = domain_event.payload["imported_at"]
        import.imported_at = Time.zone.parse(imported_at_text)
        import.save!(validate: false)
      end
      import
    end
end
