module EventHandlers
  module EntryCreated
    class BalanceCacheExpiry
      def self.call(entry)
        new(entry).call
      end

      def initialize(entry)
        @entry = entry
      end

      def call
        AccountBalanceCache.new(@entry.account).expire
      end
    end
  end
end
