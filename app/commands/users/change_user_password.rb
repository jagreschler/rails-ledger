class Users::ChangeUserPassword
  def self.call(user:, password:)
    new(user: user, password: password).call
  end

  def initialize(user:, password:)
    @user = user
    @password = password
  end

  def call
    if @password.blank?
      @user.errors.add(:password, :blank)
      raise ActiveRecord::RecordInvalid, @user
    end

    draft = User.new(password: @password)
    payload = { "password_digest" => draft.password_digest }

    User.transaction do
      store = DomainEventStore.new(user: @user)
      store.append(
        stream_id: @user.stream_id,
        stream_type: DomainEvent::STREAM_USER,
        event_type: DomainEvent::EVENT_USER_PASSWORD_CHANGED,
        payload: payload
      )
      @user.reload
    end
  end
end
