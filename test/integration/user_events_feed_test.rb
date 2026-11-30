require "test_helper"

class UserEventsFeedTest < ActionDispatch::IntegrationTest
  test "the feed includes that person's creation event and not the plain password" do
    password = "feed-secret"
    user = CreateUser.call(email_address: "Feed@Example.com", password: password)
    assert user.present?

    sign_in_as user
    get domain_events_path, as: :json

    assert_response :success
    emails = JSON.parse(response.body).map { |row| row["payload"]["email_address"] }
    assert_includes emails, "feed@example.com"
    assert_equal false, response.body.include?(password)
  end
end
