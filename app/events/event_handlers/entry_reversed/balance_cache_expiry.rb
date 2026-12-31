module EventHandlers
  module EntryReversed
    class BalanceCacheExpiry
      def self.call(entry)
        account = entry.account
        balance_cache = AccountBalanceCache.new(account)
        balance_cache.expire
      end
    end
  end
end
