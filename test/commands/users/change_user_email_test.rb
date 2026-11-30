require "test_helper"

class ChangeUserEmailTest < ActiveSupport::TestCase
  test "sign-in follows an email change" do
    user = users(:one)
    Users::ChangeUserEmail.call(user: user, email_address: "Moved@Example.com")

    signed_in_user = User.authenticate_by(email_address: "moved@example.com", password: "password")
    assert signed_in_user.present?
    previous_email_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert_nil previous_email_user
  end

  test "an email without an address form is rejected before any event" do
    user = users(:one)

    assert_no_difference -> { DomainEvent.count } do
      assert_raises(ActiveRecord::RecordInvalid) do
        Users::ChangeUserEmail.call(user: user, email_address: "not-an-email")
      end
    end

    signed_in_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert signed_in_user.present?
  end

  test "a duplicate email is rejected before any event" do
    user = users(:one)

    assert_no_difference -> { DomainEvent.count } do
      assert_raises(ActiveRecord::RecordInvalid) do
        Users::ChangeUserEmail.call(user: user, email_address: "TWO@example.com")
      end
    end

    signed_in_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert signed_in_user.present?
  end

  test "a blank email is rejected before any event" do
    user = users(:one)

    assert_no_difference -> { DomainEvent.count } do
      assert_raises(ActiveRecord::RecordInvalid) do
        Users::ChangeUserEmail.call(user: user, email_address: "")
      end
    end

    signed_in_user = User.authenticate_by(email_address: "one@example.com", password: "password")
    assert signed_in_user.present?
  end
end
