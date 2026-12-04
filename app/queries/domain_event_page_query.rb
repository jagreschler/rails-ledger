class DomainEventPageQuery
  def initialize(page_number:, after_id:, page_size:)
    @page_number = page_number
    @after_id = after_id
    @page_size = page_size
  end

  def read_events
    loaded_events
  end

  def full_page?
    loaded_events.size == @page_size
  end

  def page_number
    @page_number
  end

  def using_after_cursor?
    parsed_after_id.present?
  end

  private
    def loaded_events
      @loaded_events ||= fetch_events
    end

    def fetch_events
      ordered_events = DomainEvent.order(:id)
      bounded_events = bound_events(ordered_events)
      limited_events = bounded_events.limit(@page_size)
      limited_events.to_a
    end

    def bound_events(ordered_events)
      after_id = parsed_after_id
      if after_id.present?
        return ordered_events.where("id > ?", after_id)
      end

      row_offset = (@page_number - 1) * @page_size
      if row_offset > 0
        return ordered_events.offset(row_offset)
      end

      ordered_events
    end

    def parsed_after_id
      if @after_id.blank?
        return nil
      end

      Integer(@after_id.to_s, exception: false)
    end
end
