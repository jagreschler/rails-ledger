class Api::DomainEventsController < ApplicationController
  allow_unauthenticated_access

  PAGE_SIZE = 500
  FULL_PAGE_CACHE_CONTROL = "private, max-age=31536000, immutable"
  PARTIAL_PAGE_CACHE_CONTROL = "no-store"

  before_action :require_events_api_token
  after_action :write_cache_control_header

  def index
    page = DomainEventPage.new(
      page_number: parse_page_number,
      after_id: params[:after],
      page_size: PAGE_SIZE
    )
    domain_events = serialize_events(page.read_events)
    @cache_control_header = choose_cache_control_header(page)
    render json: { domain_events: domain_events, next_page: next_page_for(page) }
  end

  private
    def require_events_api_token
      if token_matches?
        return
      end

      @cache_control_header = PARTIAL_PAGE_CACHE_CONTROL
      head :unauthorized
      write_cache_control_header
    end

    def token_matches?
      expected_token = ENV["EVENTS_API_TOKEN"]
      provided_token = read_bearer_token
      if expected_token.blank?
        return false
      end
      if provided_token.blank?
        return false
      end

      provided_digest = Digest::SHA256.digest(provided_token)
      expected_digest = Digest::SHA256.digest(expected_token)
      ActiveSupport::SecurityUtils.secure_compare(provided_digest, expected_digest)
    end

    def read_bearer_token
      authorization = request.authorization
      if authorization.blank?
        return nil
      end

      scheme, token = authorization.split(" ", 2)
      if scheme == "Bearer"
        return token
      end

      nil
    end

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
        scrubber = DomainEventScrubber.new(domain_event)
        serialized_events << scrubber.serialize
      end
      serialized_events
    end

    def choose_cache_control_header(page)
      if page.full_page?
        return FULL_PAGE_CACHE_CONTROL
      end

      PARTIAL_PAGE_CACHE_CONTROL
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

    def write_cache_control_header
      if @cache_control_header.blank?
        return
      end

      response.commit!
      response.set_header("Cache-Control", @cache_control_header)
    end
end
