module EventHandlers
  module LedgerEventPublication
    class BalanceSnapshot
      def self.call(ledger_event)
        AccountBalanceCheckpoint.for_user(ledger_event.user).persist_if_due(ledger_event.stream_id)
      end
    end
  end
end
