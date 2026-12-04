class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create sign_in_as_guest ]
  rate_limit to: 10, within: 3.minutes, only: %i[ create sign_in_as_guest ], with: -> { redirect_to new_session_path, alert: "Try again later." }

  def new
  end

  def create
    if user = User.authenticate_by(params.permit(:email_address, :password))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "Try another email address or password."
    end
  end

  def sign_in_as_guest
    guest_user = Users::FindOrCreateGuestUser.call
    start_new_session_for guest_user
    redirect_to after_authentication_url
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
