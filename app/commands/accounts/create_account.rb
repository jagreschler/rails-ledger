class Accounts::CreateAccount
  def self.call(user:, name:)
    new(user: user, name: name).call
  end

  def initialize(user:, name:)
    @user = user
    @name = name
  end

  def call
    account = @user.accounts.new(name: @name)
    account.validate!

    stream_id = SecureRandom.uuid
    account.stream_id = stream_id

    Account.transaction do
      account.save!
      payload = {
        "id" => account.id,
        "name" => account.name,
        "user_id" => @user.id
      }
      store = DomainEventStore.new(user: @user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ACCOUNT,
        event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
        payload: payload
      )
      account
    end
  end
end
