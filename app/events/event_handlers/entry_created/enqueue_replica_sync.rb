module EventHandlers
  module EntryCreated
    class EnqueueReplicaSync
      def self.call(_entry)
        ReplicaSyncJob.perform_later
      end
    end
  end
end
