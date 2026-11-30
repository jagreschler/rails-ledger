module EventHandlers
  module EntryCreated
    class AccountPageRefresh
      include ActionView::RecordIdentifier

      def self.call(entry)
        new(entry).call
      end

      def initialize(entry)
        @entry = entry
      end

      def call
        account = @entry.account
        entries = account.entries.order(created_at: :desc).to_a

        Turbo::StreamsChannel.broadcast_replace_later_to(
          account,
          target: dom_id(account, :balance),
          partial: "accounts/balance",
          locals: { account: account }
        )

        Turbo::StreamsChannel.broadcast_replace_later_to(
          account,
          target: dom_id(account, :entries),
          partial: "accounts/entries",
          locals: { account: account, entries: entries }
        )
      end
    end
  end
end
