module EventHandlers
  module ImportCreated
    class EnqueueReplicaSync
      def self.call(_import)
        ReplicaSyncJob.perform_later
      end
    end
  end
end
