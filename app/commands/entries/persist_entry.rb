class Entries::PersistEntry
  def self.call(account:, description:, amount:, occurred_on: nil, import_stream_id: nil)
    new(
      account: account,
      description: description,
      amount: amount,
      occurred_on: occurred_on,
      import_stream_id: import_stream_id
    ).call
  end

  def initialize(account:, description:, amount:, occurred_on: nil, import_stream_id: nil)
    @account = account
    @description = description
    @amount = amount
    @occurred_on = occurred_on
    @import_stream_id = import_stream_id
  end

  def call
    stream_id = SecureRandom.uuid
    entry = @account.entries.new(
      description: @description,
      amount: @amount,
      stream_id: stream_id,
      occurred_on: @occurred_on,
      import_stream_id: @import_stream_id
    )
    user = @account.user

    Entry.transaction do
      entry.save!
      occurred_on = entry.occurred_on
      occurred_on_payload = occurred_on_text(occurred_on)
      payload = {
        "id" => entry.id,
        "description" => entry.description,
        "amount_cents" => entry.amount_cents,
        "account_id" => @account.id,
        "occurred_on" => occurred_on_payload,
        "import_stream_id" => entry.import_stream_id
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

  private
    def occurred_on_text(occurred_on)
      if occurred_on.present?
        occurred_on.iso8601
      end
    end
end
