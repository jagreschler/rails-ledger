Rails.application.config.to_prepare do
  ActiveSupport::Notifications.unsubscribe(Entry::EVENT_CREATED)

  ActiveSupport::Notifications.subscribe(Entry::EVENT_CREATED) do |event|
    EventHandlers::EntryCreated::AccountPageRefresh.call(event.payload[:entry])
  end
end
