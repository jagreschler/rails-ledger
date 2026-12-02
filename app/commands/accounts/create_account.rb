class Accounts::CreateAccount
  def self.call(user:, name:)
    new(user: user, name: name).call
  end

  def initialize(user:, name:)
    @user = user
    @name = name
  end

  def call
    draft = @user.accounts.new(name: @name)
    draft.validate!

    stream_id = SecureRandom.uuid

    Account.transaction do
      account = @user.accounts.new(name: draft.name, stream_id: stream_id)
      account.save!
      payload = {
        "id" => account.id,
        "name" => draft.name,
        "user_id" => @user.id
      }
      store = DomainEventStore.new(user: @user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ACCOUNT,
        event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
        payload: payload
      )
      Account.find_by!(stream_id: stream_id)
    end
  end
end
