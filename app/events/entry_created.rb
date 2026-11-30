module EntryCreated
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(Entry::EVENT_CREATED)

    ActiveSupport::Notifications.subscribe(Entry::EVENT_CREATED) do |event|
      entry = event.payload[:entry]
      EventHandlers::EntryCreated::BalanceCacheExpiry.call(entry)
      EventHandlers::EntryCreated::AccountPageRefresh.call(entry)
    end
  end
end
