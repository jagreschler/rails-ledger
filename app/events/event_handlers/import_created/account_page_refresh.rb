module EventHandlers
  module ImportCreated
    class AccountPageRefresh
      def self.call(import)
        account = import.account
        AccountPageRefreshJob.perform_later(account)
      end
    end
  end
end
