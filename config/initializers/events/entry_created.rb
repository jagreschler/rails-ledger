Rails.application.config.to_prepare do
  ActiveSupport::Notifications.unsubscribe(Entry::EVENT_CREATED)

  ActiveSupport::Notifications.subscribe(Entry::EVENT_CREATED) do |event|
    AccountPageBroadcast.new(event.payload[:entry]).broadcast
  end
end
