module EventHandlers
  module EntryCreated
    class ReplicaSync
      def self.call(_entry)
        ReplicaSyncJob.perform_later
      end
    end
  end
end
