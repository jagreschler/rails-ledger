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
end
