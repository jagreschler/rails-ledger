class AccountPageBroadcast
  include ActionView::RecordIdentifier

  def initialize(entry)
    @entry = entry
  end

  def broadcast
    account = @entry.account
    entries = account.entries.order(created_at: :desc)

    Turbo::StreamsChannel.broadcast_replace_to(
      account,
      target: dom_id(account, :balance),
      partial: "accounts/balance",
      locals: { account: account }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      account,
      target: dom_id(account, :entries),
      partial: "accounts/entries",
      locals: { account: account, entries: entries }
    )
  end
end
