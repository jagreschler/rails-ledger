module EventHandlers
  module ImportCreated
    class BalanceCacheExpiry
      def self.call(import)
        account = import.account
        balance_cache = AccountBalanceCache.new(account)
        balance_cache.expire
      end
    end
  end
end
