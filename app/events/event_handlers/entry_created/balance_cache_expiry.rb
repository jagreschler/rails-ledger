module EventHandlers
  module EntryCreated
    class BalanceCacheExpiry
      def self.call(entry)
        balance_cache = AccountBalanceCache.new(entry.account)
        balance_cache.expire
      end
    end
  end
end
