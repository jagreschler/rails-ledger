module LedgerEventPublication
  def self.subscribe
    ActiveSupport::Notifications.unsubscribe(LedgerEventStore::EVENT_PUBLICATION)

    ActiveSupport::Notifications.subscribe(LedgerEventStore::EVENT_PUBLICATION) do |event|
      ledger_event = event.payload[:ledger_event]
      EventHandlers::LedgerEventPublication::BalanceSnapshot.call(ledger_event)
    end
  end
end
