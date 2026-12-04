class Api::ApiController < ApplicationController
  # API callers have no session cookie, so skip login and use the bearer token check from ApiTokenAuthentication instead.
  allow_unauthenticated_access
  include ApiTokenAuthentication
end
