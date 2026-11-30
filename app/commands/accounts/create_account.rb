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
      payload = {
        "id" => next_account_id,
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

  private
    def next_account_id
      (Account.maximum(:id) || 0) + 1
    end
end
