require "test_helper"

class HomePageTest < ActionDispatch::IntegrationTest
  test "home page responds successfully and shows the Rails Ledger heading" do
    sign_in_as users(:one)

    get root_path

    assert_response :success
    assert_select "h1", "Rails Ledger"
  end
end
