module EventHandlers
  module DomainEventPublication
    class BalanceSnapshot
      def self.call(domain_event)
        AccountBalanceCheckpoint.for_user(domain_event.user).persist_if_due(domain_event.stream_id)
      end
    end
  end
end
