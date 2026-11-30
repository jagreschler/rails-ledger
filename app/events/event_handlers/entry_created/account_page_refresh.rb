module EventHandlers
  module EntryCreated
    class AccountPageRefresh
      def self.call(entry)
        AccountPageRefreshJob.perform_later(entry.account)
      end
    end
  end
end
