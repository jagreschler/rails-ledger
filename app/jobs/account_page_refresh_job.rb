class AccountPageRefreshJob < ApplicationJob
  include ActionView::RecordIdentifier

  queue_as :default

  def perform(account)
    entry_groups = account.grouped_entries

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
      locals: { account: account, entry_groups: entry_groups }
    )
  end
end
