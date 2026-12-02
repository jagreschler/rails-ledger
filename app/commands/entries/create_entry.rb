class Entries::CreateEntry
  def self.call(account:, description:, amount:)
    new(account: account, description: description, amount: amount).call
  end

  def initialize(account:, description:, amount:)
    @account = account
    @description = description
    @amount = amount
  end

  def call
    entry = @account.entries.new(description: @description, amount: @amount)
    entry.validate!

    stream_id = SecureRandom.uuid
    entry.stream_id = stream_id
    user = @account.user

    Entry.transaction do
      entry.save!
      payload = {
        "id" => entry.id,
        "description" => entry.description,
        "amount_cents" => entry.amount_cents,
        "account_id" => @account.id
      }
      store = DomainEventStore.new(user: user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ENTRY,
        event_type: DomainEvent::EVENT_ENTRY_CREATED,
        payload: payload
      )
      entry
    end
  end
end
