class CreateUser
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

    payload = {
      "email_address" => draft.email_address,
      "password_digest" => draft.password_digest
    }
    stream_id = SecureRandom.uuid

    User.transaction do
      DomainEventStore.new(user: nil).append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_USER,
        event_type: DomainEvent::EVENT_USER_CREATED,
        payload: payload
      )
      User.find_by!(stream_id: stream_id)
    end
  end
end
