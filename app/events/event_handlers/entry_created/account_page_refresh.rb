module EventHandlers
  module EntryCreated
    class AccountPageRefresh
      def self.call(entry)
        new(entry).call
      end

      def initialize(entry)
        @entry = entry
      end

      def call
        AccountPageRefreshJob.perform_later(@entry.account)
      end
    end
  end
end
