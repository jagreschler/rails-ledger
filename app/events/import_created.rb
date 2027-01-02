module ImportCreated
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEvent::EVENT_IMPORT_CREATED)

    ActiveSupport::Notifications.subscribe(DomainEvent::EVENT_IMPORT_CREATED) do |event|
      import = event.payload[:import]
      EventHandlers::ImportCreated::BalanceCacheExpiry.call(import)
      EventHandlers::ImportCreated::AccountPageRefresh.call(import)
      EventHandlers::ImportCreated::EnqueueReplicaSync.call(import)
    end
  end
end
