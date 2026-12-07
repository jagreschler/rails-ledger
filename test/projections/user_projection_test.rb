require "test_helper"

class UserProjectionTest < ActiveSupport::TestCase
  test "replaying the user stream rebuilds a person who can sign in" do
    password = "second-secret"
    user = Users::CreateUser.call(email_address: "Replay@Example.com", password: "first-secret")
    assert user.present?
    original_user_id = user.id

    Users::ChangeUserEmail.call(user: user, email_address: "After@Example.com")
    Users::ChangeUserPassword.call(user: user, password: password)
    saved_events = saved_user_events(user)

    DomainEvent.where(user_id: user.id).delete_all
    DomainEvent.where(stream_id: user.stream_id, stream_type: DomainEvent::STREAM_USER).delete_all
    user.delete

    projection = UserProjection.new
    rebuilt_user = nil
    saved_events.each do |saved_event|
      domain_event = DomainEvent.new(
        user_id: saved_event["user_id"],
        stream_id: saved_event["stream_id"],
        stream_type: saved_event["stream_type"],
        event_type: saved_event["event_type"],
        payload: saved_event["payload"],
        sequence: saved_event["sequence"]
      )
      rebuilt_user = projection.apply(domain_event)
    end

    assert_equal original_user_id, rebuilt_user.id
    signed_in_user = User.authenticate_by(email_address: "after@example.com", password: password)
    assert_equal rebuilt_user, signed_in_user
    assert_equal original_user_id, signed_in_user.id
    previous_password_user = User.authenticate_by(email_address: "after@example.com", password: "first-secret")
    assert_nil previous_password_user
    previous_email_user = User.authenticate_by(email_address: "replay@example.com", password: password)
    assert_nil previous_email_user
  end

  private
    def saved_user_events(user)
      events = DomainEvent.where(stream_id: user.stream_id, stream_type: DomainEvent::STREAM_USER).order(:sequence, :id)
      events.map do |domain_event|
        {
          "user_id" => domain_event.user_id,
          "stream_id" => domain_event.stream_id,
          "stream_type" => domain_event.stream_type,
          "event_type" => domain_event.event_type,
          "payload" => domain_event.payload,
          "sequence" => domain_event.sequence
        }
      end
    end
end
