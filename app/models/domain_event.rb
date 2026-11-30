class DomainEvent < ApplicationRecord
  EVENT_DEPOSITED = "account.deposited"
  EVENT_WITHDRAWN = "account.withdrawn"
  EVENT_USER_CREATED = "user.created"
  EVENT_USER_EMAIL_CHANGED = "user.email_changed"
  EVENT_USER_PASSWORD_CHANGED = "user.password_changed"

  STREAM_ACCOUNT = "account"
  STREAM_USER = "user"

  belongs_to :user, optional: true

  def readonly?
    persisted?
  end
end
