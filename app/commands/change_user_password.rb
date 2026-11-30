class ChangeUserPassword
  def self.call(user:, password:)
    new(user: user, password: password).call
  end

  def initialize(user:, password:)
    @user = user
    @password = password
  end

  def call
    draft = User.new(password: @password)
    password_digest = draft.password_digest
    if password_digest.nil?
      @user
    else
      payload = { "password_digest" => password_digest }
      User.transaction do
        DomainEventStore.new(user: @user).append(
          stream_id: @user.stream_id,
          stream_type: DomainEvent::STREAM_USER,
          event_type: DomainEvent::EVENT_USER_PASSWORD_CHANGED,
          payload: payload
        )
        @user.reload
      end
    end
  end
end
