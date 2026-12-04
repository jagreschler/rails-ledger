require "test_helper"

class SignInTest < ActionDispatch::IntegrationTest
  test "a visitor who is not signed in is sent to the sign-in page" do
    get root_path

    assert_redirected_to new_session_path
  end

  test "a user with the right email and password can sign in and sees the home page" do
    post session_path, params: { email_address: users(:one).email_address, password: "password" }

    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "h1", "Rails Ledger"
  end

  test "a signed-in user can sign out and is sent back to sign-in" do
    sign_in_as users(:one)

    get root_path
    assert_select "button", "Sign out"

    delete session_path

    assert_redirected_to new_session_path
    follow_redirect!
    assert_response :success
  end

  test "try as guest signs the visitor in as the guest and lands on the app" do
    get new_session_path

    assert_response :success
    assert_select "button", "Try as guest"

    assert_difference -> { User.count }, 1 do
      post guest_session_path
    end

    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "h1", "Rails Ledger"
    assert_select "button", "Sign out"

    session_record = Session.last
    guest_user = session_record.user
    assert guest_user.present?
  end

  test "try as guest a second time signs in as the same guest" do
    post guest_session_path
    follow_redirect!
    session_record = Session.last
    first_guest = session_record.user

    delete session_path

    assert_no_difference -> { User.count } do
      post guest_session_path
    end

    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "h1", "Rails Ledger"

    session_record = Session.last
    second_guest = session_record.user
    assert_equal first_guest, second_guest

    created_events = DomainEvent.where(
      stream_id: first_guest.stream_id,
      event_type: DomainEvent::EVENT_USER_CREATED
    )
    assert_equal 1, created_events.count
  end
end
