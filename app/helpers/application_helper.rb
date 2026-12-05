module ApplicationHelper
  def show_alert?
    flash[:alert].present?
  end

  def show_notice?
    flash[:notice].present?
  end

  def show_reset_fake_data_button?
    user = Current.user
    if user.nil?
      return false
    end

    user.guest?
  end
end
