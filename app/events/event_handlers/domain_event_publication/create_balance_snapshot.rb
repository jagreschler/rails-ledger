module EventHandlers
  module DomainEventPublication
    class CreateBalanceSnapshot
      def self.call(domain_event)
        AccountBalanceCheckpoint.for_user(domain_event.user).persist_if_due(
          domain_event.stream_id,
          event_sequence: domain_event.sequence
        )
      end
    end
  end
end
