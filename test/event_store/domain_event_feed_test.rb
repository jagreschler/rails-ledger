require "test_helper"

class DomainEventFeedTest < ActiveSupport::TestCase
  test "a person's feed includes their user.created event and another person's feed does not" do
    user = CreateUser.call(email_address: "Feed.One@Example.com", password: "secret-pass")
    other_user = CreateUser.call(email_address: "Feed.Two@Example.com", password: "secret-pass")

    creation_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    assert_includes DomainEventFeed.new(user: user).records, creation_event
    assert_equal false, DomainEventFeed.new(user: other_user).records.include?(creation_event)
  end
end
