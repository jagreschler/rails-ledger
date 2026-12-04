module ApiTokenAuthentication
  extend ActiveSupport::Concern

  included do
    before_action :require_api_token
  end

  private
    def require_api_token
      if token_matches?
        return
      end

      no_store
      head :unauthorized
    end

    def token_matches?
      expected_token = ENV["EVENTS_API_TOKEN"]
      if expected_token.blank?
        return false
      end

      authenticate_with_http_token do |provided_token, _options|
        ActiveSupport::SecurityUtils.secure_compare(provided_token, expected_token)
      end
    end
end
