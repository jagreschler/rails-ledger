module EventHandlers
  module DomainEventPublication
    class EnqueueReplicaSync
      def self.call(_domain_event)
        ReplicaSyncJob.perform_later
      end
    end
  end
end
