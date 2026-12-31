module EventHandlers
  module DomainEventPublication
    class EnqueueReplicaSync
      def self.call(domain_event)
        event_type = domain_event.event_type
        if event_type == DomainEvent::EVENT_ENTRY_CREATED
          return
        end

        ReplicaSyncJob.perform_later
      end
    end
  end
end
