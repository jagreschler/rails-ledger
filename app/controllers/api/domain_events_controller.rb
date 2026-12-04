class Api::DomainEventsController < Api::ApiController
  PAGE_SIZE = 500

  def index
    page = DomainEventPageQuery.new(
      page_number: parse_page_number,
      after_id: params[:after],
      page_size: PAGE_SIZE
    )
    domain_events = serialize_events(page.read_events)
    assign_page_cache(page)
    render json: { domain_events: domain_events, next_page: next_page_for(page) }
  end

  private
    def parse_page_number
      raw_page = params[:page].to_i
      if raw_page < 1
        return 1
      end

      raw_page
    end

    def serialize_events(domain_events)
      serialized_events = []
      domain_events.each do |domain_event|
        serializer = ScrubbedDomainEventSerializer.new(domain_event)
        serialized_events << serializer.serialize
      end
      serialized_events
    end

    def assign_page_cache(page)
      if page.full_page?
        expires_in 1.year, public: false, immutable: true
        return
      end

      no_store
    end

    def next_page_for(page)
      if page.full_page? == false
        return nil
      end

      if page.using_after_cursor?
        last_event = page.read_events.last
        return api_domain_events_path(after: last_event.id)
      end

      api_domain_events_path(page: page.page_number + 1)
    end
end
