module EntryCreated
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEvent::EVENT_ENTRY_CREATED)

    ActiveSupport::Notifications.subscribe(DomainEvent::EVENT_ENTRY_CREATED) do |event|
      entry = event.payload[:entry]
      EventHandlers::EntryCreated::BalanceCacheExpiry.call(entry)
      EventHandlers::EntryCreated::AccountPageRefresh.call(entry)
      EventHandlers::EntryCreated::EnqueueReplicaSync.call(entry)
    end
  end
end
