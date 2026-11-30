module EventHandlers
  module EntryCreated
    class BalanceCacheExpiry
      def self.call(entry)
        AccountBalanceCache.new(entry.account).expire
      end
    end
  end
end
