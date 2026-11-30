module DomainEventPublication
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(DomainEventStore::EVENT_PUBLICATION)

    ActiveSupport::Notifications.subscribe(DomainEventStore::EVENT_PUBLICATION) do |event|
      domain_event = event.payload[:domain_event]
      EventHandlers::DomainEventPublication::CreateBalanceSnapshot.call(domain_event)
    end
  end
end
