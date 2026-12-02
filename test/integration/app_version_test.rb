require "test_helper"

class AppVersionTest < ActionDispatch::IntegrationTest
  test "the sign-in footer shows the version from VERSION" do
    version_path = Rails.root.join("VERSION")
    version_file = File.read(version_path)
    version = version_file.strip

    get new_session_path

    assert_response :success
    assert_select "footer", "v#{version}"
  end
end
