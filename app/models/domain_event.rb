class DomainEvent < ApplicationRecord
  EVENT_ACCOUNT_CREATED = "account.created"
  EVENT_ACCOUNT_RENAMED = "account.renamed"
  EVENT_ACCOUNT_CLOSED = "account.closed"
  EVENT_ENTRY_CREATED = "entry.created"
  EVENT_ENTRY_REVERSED = "entry.reversed"
  EVENT_USER_CREATED = "user.created"
  EVENT_USER_EMAIL_CHANGED = "user.email_changed"
  EVENT_USER_PASSWORD_CHANGED = "user.password_changed"
  EVENT_BANK_CSV_IMPORTED = "bank_csv.imported"

  STREAM_ACCOUNT = "account"
  STREAM_USER = "user"
  STREAM_ENTRY = "entry"
  STREAM_BANK_CSV = "bank_csv"

  belongs_to :user, optional: true

  def readonly?
    persisted?
  end
end
