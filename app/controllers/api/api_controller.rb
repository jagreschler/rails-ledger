class Api::ApiController < ApplicationController
  allow_unauthenticated_access
  include ApiTokenAuthentication
end
