require "test_helper"

class DomainEventTest < ActiveSupport::TestCase
  test "a saved event cannot be changed" do
    event = DomainEvent.create!(
      user: users(:one),
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: { "name" => "Checking" },
      sequence: 1
    )

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      event.update!(payload: { "name" => "Savings" })
    end

    assert_equal "Checking", event.reload.payload["name"]
  end

  test "a saved event cannot be destroyed" do
    event = DomainEvent.create!(
      user: users(:one),
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: { "name" => "Checking" },
      sequence: 1
    )

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      event.destroy!
    end

    assert DomainEvent.exists?(event.id)
  end
end
