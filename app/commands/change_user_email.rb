class ChangeUserEmail
  def self.call(user:, email_address:)
    new(user: user, email_address: email_address).call
  end

  def initialize(user:, email_address:)
    @user = user
    @email_address = email_address
  end

  def call
    @user.email_address = @email_address
    @user.validate!
    payload = { "email_address" => @user.email_address }

    User.transaction do
      DomainEventStore.new(user: @user).append(
        stream_id: @user.stream_id,
        stream_type: DomainEvent::STREAM_USER,
        event_type: DomainEvent::EVENT_USER_EMAIL_CHANGED,
        payload: payload
      )
      @user.reload
    end
  end
end
