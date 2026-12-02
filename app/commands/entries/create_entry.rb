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
    draft = @account.entries.new(description: @description, amount: @amount)
    draft.validate!

    stream_id = SecureRandom.uuid
    user = @account.user

    Entry.transaction do
      entry = @account.entries.new(
        description: draft.description,
        amount_cents: draft.amount_cents,
        stream_id: stream_id
      )
      entry.save!
      payload = {
        "id" => entry.id,
        "description" => draft.description,
        "amount_cents" => draft.amount_cents,
        "account_id" => @account.id
      }
      store = DomainEventStore.new(user: user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ENTRY,
        event_type: DomainEvent::EVENT_ENTRY_CREATED,
        payload: payload
      )
      Entry.find_by!(stream_id: stream_id)
    end
  end
end
