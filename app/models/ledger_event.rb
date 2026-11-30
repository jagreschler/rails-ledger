class LedgerEvent < ApplicationRecord
  EVENT_DEPOSITED = "account.deposited"
  EVENT_WITHDRAWN = "account.withdrawn"
  EVENT_RECORDED = "entry.recorded"

  STREAM_ACCOUNT = "account"
  STREAM_ENTRY = "entry"

  def readonly?
    persisted?
  end
end
