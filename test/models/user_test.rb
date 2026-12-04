require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "guest? is true for the shared guest email and false for another" do
    guest = User.new(email_address: Users::FindOrCreateGuestUser::EMAIL_ADDRESS)
    other_user = User.new(email_address: "someone@example.com")

    assert_equal true, guest.guest?
    assert_equal false, other_user.guest?
  end
end
