require "test_helper"

class ChangeUserPasswordTest < ActiveSupport::TestCase
  test "sign-in follows a password change and the plain password is not kept" do
    user = users(:one)
    password = "replacement-secret"
    Users::ChangeUserPassword.call(user: user, password: password)

    signed_in_user = User.authenticate_by(email_address: "one@example.com", password: password)
    assert signed_in_user.present?
    previous_password_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert_nil previous_password_user

    DomainEvent.where(stream_type: DomainEvent::STREAM_USER, stream_id: user.stream_id).find_each do |domain_event|
      domain_event.payload.each_value do |value|
        assert_equal false, value.to_s.include?(password)
      end
    end
  end

  test "a blank password is rejected before any event" do
    user = users(:one)

    assert_no_difference -> { DomainEvent.count } do
      assert_raises(ActiveRecord::RecordInvalid) do
        Users::ChangeUserPassword.call(user: user, password: "")
      end
    end

    signed_in_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert signed_in_user.present?
  end
end
