Rails.application.config.to_prepare do
  ActiveSupport::Notifications.unsubscribe(Entry::CREATED_EVENT)

  ActiveSupport::Notifications.subscribe(Entry::CREATED_EVENT) do |event|
    AccountPageBroadcast.new(event.payload[:entry]).broadcast
  end
end
