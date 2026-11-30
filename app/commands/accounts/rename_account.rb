class Accounts::RenameAccount
  def self.call(account:, name:)
    new(account: account, name: name).call
  end

  def initialize(account:, name:)
    @account = account
    @name = name
  end

  def call
    @account.name = @name
    @account.validate!
    payload = { "name" => @account.name }

    Account.transaction do
      store = DomainEventStore.new(user: @account.user)
      store.append(
        stream_id: @account.stream_id,
        stream_type: DomainEvent::STREAM_ACCOUNT,
        event_type: DomainEvent::EVENT_ACCOUNT_RENAMED,
        payload: payload
      )
      @account.reload
    end
  end
end
