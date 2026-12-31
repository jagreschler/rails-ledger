module EventHandlers
  module EntryReversed
    class AccountPageRefresh
      def self.call(entry)
        account = entry.account
        AccountPageRefreshJob.perform_later(account)
      end
    end
  end
end
