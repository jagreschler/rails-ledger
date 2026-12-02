class Users::CreateUser
  def self.call(email_address:, password:)
    new(email_address: email_address, password: password).call
  end

  def initialize(email_address:, password:)
    @email_address = email_address
    @password = password
  end

  def call
    draft = User.new(email_address: @email_address, password: @password)
    draft.validate!(:create)

    stream_id = SecureRandom.uuid

    User.transaction do
      user = User.new(
        email_address: draft.email_address,
        password_digest: draft.password_digest,
        stream_id: stream_id
      )
      user.save!
      payload = {
        "id" => user.id,
        "email_address" => draft.email_address,
        "password_digest" => draft.password_digest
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
