class Entries::ReverseEntry
  class Refused < StandardError; end

  def self.call(entry:, user:)
    new(entry: entry, user: user).call
  end

  def initialize(entry:, user:)
    @entry = entry
    @user = user
  end

  def call
    reversal = Entry.transaction do
      current_entry = Entry.lock.find(@entry.id)
      refuse_when_not_allowed(current_entry)
      persist_reversal(current_entry)
    end
    publish_reversed(reversal)
    reversal
  end

  private
    def publish_reversed(reversal)
      ActiveRecord.after_all_transactions_commit do
        ActiveSupport::Notifications.instrument(DomainEvent::EVENT_ENTRY_REVERSED, entry: reversal)
      end
    end

    def refuse_when_not_allowed(entry)
      account = entry.account
      if account.user_id == @user.id
        refuse_when_reversed(entry)
      else
        raise Refused, "You can only reverse your own entries"
      end
    end

    def refuse_when_reversed(entry)
      if entry.reversal_of_stream_id.present?
        raise Refused, "A reversal cannot be reversed"
      end

      if entry.reversal_initiated_at.present?
        raise Refused, "An entry can be reversed only once"
      end
    end

    def persist_reversal(entry)
      account = entry.account
      stream_id = SecureRandom.uuid
      initiated_at = Time.current
      reversal_initiated_at = initiated_at.iso8601
      description = "Reversal of: #{entry.description}"
      opposite_amount_cents = -entry.amount_cents
      reversal = account.entries.new(
        description: description,
        amount_cents: opposite_amount_cents,
        stream_id: stream_id
      )
      reversal.save!

      payload = {
        "id" => reversal.id,
        "description" => reversal.description,
        "amount_cents" => reversal.amount_cents,
        "account_id" => account.id,
        "reversal_of_stream_id" => entry.stream_id,
        "reversal_initiated_at" => reversal_initiated_at
      }
      store = DomainEventStore.new(user: @user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_ENTRY,
        event_type: DomainEvent::EVENT_ENTRY_REVERSED,
        payload: payload
      )
      reversal.reload
    end
end
