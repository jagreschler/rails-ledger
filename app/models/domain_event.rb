class DomainEvent < ApplicationRecord
  EVENT_DEPOSITED = "account.deposited"
  EVENT_WITHDRAWN = "account.withdrawn"

  STREAM_ACCOUNT = "account"

  belongs_to :user

  def readonly?
    persisted?
  end
end
