module ApplicationHelper
  def show_alert?
    flash[:alert].present?
  end

  def show_notice?
    flash[:notice].present?
  end
end
