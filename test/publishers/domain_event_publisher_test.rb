require "test_helper"

class DomainEventPublisherTest < ActiveSupport::TestCase
  test "a subscriber hears the event after the surrounding transaction commits" do
    heard = []
    subscriber = ActiveSupport::Notifications.subscribe("ledger.test") do |_name, _start, _finish, _id, payload|
      heard << payload
    end

    ActiveRecord::Base.transaction do
      publisher = DomainEventPublisher.new
      publisher.publish("ledger.test", marker: "committed")
      assert_equal [], heard
    end

    assert_equal 1, heard.size
    first_payload = heard.first
    assert_equal "committed", first_payload[:marker]
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end

  test "a subscriber hears nothing if the transaction rolls back" do
    heard = []
    subscriber = ActiveSupport::Notifications.subscribe("ledger.test") do |_name, _start, _finish, _id, payload|
      heard << payload
    end

    ActiveRecord::Base.transaction do
      publisher = DomainEventPublisher.new
      publisher.publish("ledger.test", marker: "rolled-back")
      raise ActiveRecord::Rollback
    end

    assert_equal [], heard
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end
end
