require "test_helper"

class CreateUserTest < ActiveSupport::TestCase
  test "a new person can sign in and the plain password is not kept" do
    password = "plain-secret"
    CreateUser.call(email_address: "Safe@Example.com", password: password)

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
end
