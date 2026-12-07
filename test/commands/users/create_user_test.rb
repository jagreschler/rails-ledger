require "test_helper"

class CreateUserTest < ActiveSupport::TestCase
  test "a new person can sign in and the plain password is not kept" do
    password = "plain-secret"
    Users::CreateUser.call(email_address: "Safe@Example.com", password: password)

    signed_in_user = User.authenticate_by(email_address: "safe@example.com", password: password)
    assert signed_in_user.present?
    wrong_password_user = User.authenticate_by(email_address: "safe@example.com", password: "wrong-secret")
    assert_nil wrong_password_user

    DomainEvent.where(stream_type: DomainEvent::STREAM_USER, stream_id: signed_in_user.stream_id).find_each do |domain_event|
      domain_event.payload.each_value do |value|
        assert_equal false, value.to_s.include?(password)
      end
    end
  end

  test "two new users get different ids that match their created events" do
    first_user = Users::CreateUser.call(email_address: "first@example.com", password: "secret-pass")
    second_user = Users::CreateUser.call(email_address: "second@example.com", password: "secret-pass")

    assert_not_equal first_user.id, second_user.id
    first_event = DomainEvent.find_by!(stream_id: first_user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    second_event = DomainEvent.find_by!(stream_id: second_user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    assert_equal first_user.id, first_event.payload["id"]
    assert_equal second_user.id, second_event.payload["id"]
  end

  test "creating a user publishes user.created and builds the user record" do
    password = "secret-pass"
    user = Users::CreateUser.call(email_address: "Owned@Example.com", password: password)

    signed_in_user = User.authenticate_by(email_address: "owned@example.com", password: password)
    assert_equal user, signed_in_user

    domain_event = DomainEvent.find_by(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    assert_nil domain_event.user_id
  end

  test "a blank email is rejected before any event" do
    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { User.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Users::CreateUser.call(email_address: "", password: "secret-pass")
        end
      end
    end
  end

  test "an email without an address form is rejected before any event" do
    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { User.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Users::CreateUser.call(email_address: "not-an-email", password: "secret-pass")
        end
      end
    end
  end

  test "a duplicate email is rejected before any event" do
    Users::CreateUser.call(email_address: "taken@example.com", password: "secret-pass")

    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { User.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Users::CreateUser.call(email_address: "Taken@Example.com", password: "other-pass")
        end
      end
    end

    other_password_user = User.authenticate_by(email_address: "taken@example.com", password: "other-pass")
    assert_nil other_password_user
  end

  test "a blank password is rejected before any event" do
    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { User.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Users::CreateUser.call(email_address: "person@example.com", password: "")
        end
      end
    end

    signed_in_user = User.authenticate_by(email_address: "person@example.com", password: "")
    assert_nil signed_in_user
  end
end
