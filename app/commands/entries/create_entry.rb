class Entries::CreateEntry
  def self.call(account:, description:, amount:, occurred_on: nil)
    new(
      account: account,
      description: description,
      amount: amount,
      occurred_on: occurred_on
    ).call
  end

  def initialize(account:, description:, amount:, occurred_on: nil)
    @account = account
    @description = description
    @amount = amount
    @occurred_on = occurred_on
  end

  def call
    stream_id = SecureRandom.uuid
    entry = @account.entries.new(
      description: @description,
      amount: @amount,
      stream_id: stream_id,
      occurred_on: @occurred_on
    )
    user = @account.user

    Entry.transaction do
      entry.save!
      occurred_on = entry.occurred_on
      occurred_on_payload = occurred_on&.iso8601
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
    publish_created(entry)
    entry
  end

  private
    def publish_created(entry)
      ActiveRecord.after_all_transactions_commit do
        ActiveSupport::Notifications.instrument(DomainEvent::EVENT_ENTRY_CREATED, entry: entry)
      end
    end
end
