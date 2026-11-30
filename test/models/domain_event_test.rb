require "test_helper"

class DomainEventTest < ActiveSupport::TestCase
  test "a saved event cannot be changed" do
    event = DomainEvent.create!(
      user: users(:one),
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { "amount_cents" => 100 },
      sequence: 1
    )

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      event.update!(payload: { "amount_cents" => 1 })
    end

    assert_equal 100, event.reload.payload["amount_cents"]
  end

  test "a saved event cannot be destroyed" do
    event = DomainEvent.create!(
      user: users(:one),
      stream_id: "checking",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_DEPOSITED,
      payload: { "amount_cents" => 100 },
      sequence: 1
    )

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      event.destroy!
    end

    assert DomainEvent.exists?(event.id)
  end
end
