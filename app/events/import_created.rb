module ImportCreated
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEvent::EVENT_IMPORT_CREATED)

    ActiveSupport::Notifications.subscribe(DomainEvent::EVENT_IMPORT_CREATED) do |event|
      import = event.payload[:import]
      EventHandlers::EntryCreated::BalanceCacheExpiry.call(import)
      EventHandlers::EntryCreated::AccountPageRefresh.call(import)
    end
  end
end
