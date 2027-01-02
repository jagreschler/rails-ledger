module DomainEventPublication
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEventStore::EVENT_PUBLICATION)

    ActiveSupport::Notifications.subscribe(DomainEventStore::EVENT_PUBLICATION) do |event|
      domain_event = event.payload[:domain_event]
      if domain_event.stream_type == DomainEvent::STREAM_ACCOUNT
        EventHandlers::DomainEventPublication::EnqueueReplicaSync.call(domain_event)
        EventHandlers::DomainEventPublication::UpdateAccountRecord.call(domain_event)
        EventHandlers::DomainEventPublication::CreateBalanceSnapshot.call(domain_event)
      end
      if domain_event.stream_type == DomainEvent::STREAM_USER
        EventHandlers::DomainEventPublication::EnqueueReplicaSync.call(domain_event)
        EventHandlers::DomainEventPublication::UpdateUserRecord.call(domain_event)
      end
      if domain_event.stream_type == DomainEvent::STREAM_ENTRY
        EventHandlers::DomainEventPublication::UpdateEntryRecord.call(domain_event)
      end
      if domain_event.stream_type == DomainEvent::STREAM_IMPORT
        EventHandlers::DomainEventPublication::UpdateImportRecord.call(domain_event)
      end
    end
  end
end
