require "test_helper"

class ChangeUserEmailTest < ActiveSupport::TestCase
  test "sign-in follows an email change" do
    user = users(:one)
    ChangeUserEmail.call(user: user, email_address: "Moved@Example.com")

    signed_in_user = User.authenticate_by(email_address: "moved@example.com", password: "password")
    assert signed_in_user.present?
    previous_email_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert_nil previous_email_user
  end
end
