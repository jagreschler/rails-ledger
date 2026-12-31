module EntryReversed
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEvent::EVENT_ENTRY_REVERSED)

    ActiveSupport::Notifications.subscribe(DomainEvent::EVENT_ENTRY_REVERSED) do |event|
      entry = event.payload[:entry]
      EventHandlers::EntryReversed::BalanceCacheExpiry.call(entry)
      EventHandlers::EntryReversed::AccountPageRefresh.call(entry)
    end
  end
end
