require "test_helper"

class CreateEntryTest < ActiveSupport::TestCase
  test "creating an entry publishes entry.created and builds the entry" do
    account = accounts(:checking)

    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    assert_equal "Paycheck", entry.description
    assert_equal 1250, entry.amount_cents
    assert_equal account.id, entry.account_id
    domain_event = DomainEvent.find_by!(stream_id: entry.stream_id, event_type: DomainEvent::EVENT_ENTRY_CREATED)
    assert_equal DomainEvent::STREAM_ENTRY, domain_event.stream_type
    assert_equal entry.id, domain_event.payload["id"]
    assert_equal "Paycheck", domain_event.payload["description"]
    assert_equal 1250, domain_event.payload["amount_cents"]
    assert_equal account.id, domain_event.payload["account_id"]
  end

  test "two entries get different ids when the max id is stale" do
    account = accounts(:checking)

    with_stale_maximum(Entry) do
      first_entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "10.00")
      second_entry = Entries::CreateEntry.call(account: account, description: "Groceries", amount: "-3.00")

      assert_not_equal first_entry.id, second_entry.id
    end
  end

  test "a blank description is rejected before any event" do
    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { Entry.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Entries::CreateEntry.call(account: accounts(:checking), description: "", amount: "12.50")
        end
      end
    end
  end
end
