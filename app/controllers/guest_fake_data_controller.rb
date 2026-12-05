class GuestFakeDataController < ApplicationController
  def create
    Users::ResetGuestFakeData.call(user: Current.user)
    redirect_to accounts_path, notice: "Fake data was reset."
  rescue Users::ResetGuestFakeData::Refused => refusal
    redirect_to root_path, alert: refusal.message
  end
end
