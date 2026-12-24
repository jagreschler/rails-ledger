require "test_helper"

class EntryProjectionTest < ActiveSupport::TestCase
  test "entry.created builds the entry row and another stream does not" do
    account = accounts(:checking)
    domain_event = DomainEvent.new(
      stream_id: "entry-stream",
      stream_type: DomainEvent::STREAM_ENTRY,
      event_type: DomainEvent::EVENT_ENTRY_CREATED,
      payload: {
        "id" => 9_000_101,
        "description" => "Paycheck",
        "amount_cents" => 1250,
        "account_id" => account.id
      }
    )
    other_event = DomainEvent.new(
      stream_id: "person-stream",
      stream_type: DomainEvent::STREAM_USER,
      event_type: DomainEvent::EVENT_USER_CREATED,
      payload: {}
    )

    projection = EntryProjection.new
    entry = projection.apply(domain_event)

    assert_equal 9_000_101, entry.id
    assert_equal "entry-stream", entry.stream_id
    assert_equal "Paycheck", entry.description
    assert_equal 1250, entry.amount_cents
    assert_equal account.id, entry.account_id

    assert_no_difference -> { Entry.count } do
      other_projection = EntryProjection.new
      other_projection.apply(other_event)
    end
  end

  test "replaying an old entry.created without occurred_on leaves the date empty" do
    account = accounts(:checking)
    domain_event = DomainEvent.new(
      stream_id: "old-entry-stream",
      stream_type: DomainEvent::STREAM_ENTRY,
      event_type: DomainEvent::EVENT_ENTRY_CREATED,
      payload: {
        "id" => 9_000_102,
        "description" => "Paycheck",
        "amount_cents" => 1250,
        "account_id" => account.id
      }
    )

    projection = EntryProjection.new
    entry = projection.apply(domain_event)

    assert_equal "Paycheck", entry.description
    assert_nil entry.occurred_on
  end

  test "replaying entry.created with occurred_on rebuilds the bank date" do
    account = accounts(:checking)
    domain_event = DomainEvent.new(
      stream_id: "dated-entry-stream",
      stream_type: DomainEvent::STREAM_ENTRY,
      event_type: DomainEvent::EVENT_ENTRY_CREATED,
      payload: {
        "id" => 9_000_103,
        "description" => "Paycheck",
        "amount_cents" => 1250,
        "account_id" => account.id,
        "occurred_on" => "2026-11-15"
      }
    )

    projection = EntryProjection.new
    entry = projection.apply(domain_event)

    assert_equal Date.new(2026, 11, 15), entry.occurred_on
  end
end
