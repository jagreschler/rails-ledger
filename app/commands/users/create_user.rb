class Users::CreateUser
  def self.call(email_address:, password:)
    new(email_address: email_address, password: password).call
  end

  def initialize(email_address:, password:)
    @email_address = email_address
    @password = password
  end

  def call
    user = User.new(email_address: @email_address, password: @password)
    user.validate!(:create)

    stream_id = SecureRandom.uuid
    user.stream_id = stream_id

    User.transaction do
      user.save!
      payload = {
        "id" => user.id,
        "email_address" => user.email_address,
        "password_digest" => user.password_digest
      }
      store = DomainEventStore.new(user: nil)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_USER,
        event_type: DomainEvent::EVENT_USER_CREATED,
        payload: payload
      )
      user
    end
  end
end
