module ApplicationHelper
  def show_alert?
    flash[:alert].present?
  end

  def show_notice?
    flash[:notice].present?
  end

  def show_reset_fake_data_button?
    guest_user = Current.user
    if guest_user.nil?
      return false
    end

    guest_user.email_address == Users::FindOrCreateGuestUser::EMAIL_ADDRESS
  end
end
