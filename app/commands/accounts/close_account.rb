class Accounts::CloseAccount
  def self.call(account:)
    new(account: account).call
  end

  def initialize(account:)
    @account = account
  end

  def call
    closed_at = Time.current
    payload = { "closed_at" => closed_at.iso8601 }

    Account.transaction do
      store = DomainEventStore.new(user: @account.user)
      store.append(
        stream_id: @account.stream_id,
        stream_type: DomainEvent::STREAM_ACCOUNT,
        event_type: DomainEvent::EVENT_ACCOUNT_CLOSED,
        payload: payload
      )
      @account.reload
    end
  end
end
