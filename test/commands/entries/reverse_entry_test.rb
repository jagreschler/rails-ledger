require "test_helper"

class ReverseEntryTest < ActiveSupport::TestCase
  test "reversing an entry offsets it so the balance is zero" do
    account = accounts(:checking)
    user = users(:one)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    reversal = Entries::ReverseEntry.call(entry: entry, user: user)

    assert_equal "Reversal of: Paycheck", reversal.description
    assert_equal(-1250, reversal.amount_cents)
    assert_equal entry.stream_id, reversal.reversal_of_stream_id
    assert_nil entry.reload.reversal_of_stream_id
    assert reversal.reversal_initiated_at.present?
    assert_equal reversal.reversal_initiated_at, entry.reversal_initiated_at
    assert_equal 0, account.balance_cents

    domain_event = DomainEvent.find_by!(stream_id: reversal.stream_id, event_type: DomainEvent::EVENT_ENTRY_REVERSED)
    assert_equal DomainEvent::STREAM_ENTRY, domain_event.stream_type
    assert_equal reversal.id, domain_event.payload["id"]
    assert_equal "Reversal of: Paycheck", domain_event.payload["description"]
    assert_equal(-1250, domain_event.payload["amount_cents"])
    assert_equal account.id, domain_event.payload["account_id"]
    assert_equal entry.stream_id, domain_event.payload["reversal_of_stream_id"]
    assert domain_event.payload["reversal_initiated_at"].present?
  end

  test "replaying entry.reversed rebuilds the reversal and marks the original" do
    account = accounts(:checking)
    user = users(:one)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
    Entries::ReverseEntry.call(entry: entry, user: user)
    events = DomainEvent.where(stream_type: DomainEvent::STREAM_ENTRY).order(:id).to_a

    Entry.delete_all
    projection = EntryProjection.new
    events.each do |domain_event|
      projection.apply(domain_event)
    end

    restored_original = Entry.find(entry.id)
    restored_reversal = Entry.find_by!(reversal_of_stream_id: entry.stream_id)
    assert_equal "Paycheck", restored_original.description
    assert_equal 1250, restored_original.amount_cents
    assert_nil restored_original.reversal_of_stream_id
    assert restored_original.reversal_initiated_at.present?
    assert_equal "Reversal of: Paycheck", restored_reversal.description
    assert_equal(-1250, restored_reversal.amount_cents)
    assert_equal account.id, restored_reversal.account_id
    assert_equal restored_original.reversal_initiated_at, restored_reversal.reversal_initiated_at
    assert_equal 0, restored_original.amount_cents + restored_reversal.amount_cents
  end

  test "a second reverse is refused" do
    account = accounts(:checking)
    user = users(:one)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
    Entries::ReverseEntry.call(entry: entry, user: user)

    error = assert_no_difference -> { Entry.count } do
      assert_no_difference -> { DomainEvent.count } do
        assert_raises(Entries::ReverseEntry::Refused) do
          Entries::ReverseEntry.call(entry: entry, user: user)
        end
      end
    end

    assert_equal "An entry can be reversed only once", error.message
    assert_equal 0, account.balance_cents
  end

  test "a reversal cannot be reversed" do
    account = accounts(:checking)
    user = users(:one)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
    reversal = Entries::ReverseEntry.call(entry: entry, user: user)

    error = assert_no_difference -> { Entry.count } do
      assert_raises(Entries::ReverseEntry::Refused) do
        Entries::ReverseEntry.call(entry: reversal, user: user)
      end
    end

    assert_equal "A reversal cannot be reversed", error.message
    assert_equal 0, account.balance_cents
  end

  test "a user can reverse only their own entries" do
    account = accounts(:checking)
    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    error = assert_no_difference -> { Entry.count } do
      assert_no_difference -> { DomainEvent.count } do
        assert_raises(Entries::ReverseEntry::Refused) do
          Entries::ReverseEntry.call(entry: entry, user: users(:two))
        end
      end
    end

    assert_equal "You can only reverse your own entries", error.message
    assert_nil entry.reload.reversal_initiated_at
    assert_equal 1250, account.balance_cents
  end
end
