require "test_helper"

class PullRequestVersionTest < ActiveSupport::TestCase
  test "a pull request version matches 0.<number>.0" do
    version = PullRequestVersion.new(pull_request_number: 49, candidate_version: "0.49.0\n")

    assert_equal true, version.matches?
    assert_equal "0.49.0", version.expected_version
  end

  test "a different version fails" do
    patch_version = PullRequestVersion.new(pull_request_number: 49, candidate_version: "0.49.1")
    major_version = PullRequestVersion.new(pull_request_number: 49, candidate_version: "1.49.0")

    assert_equal false, patch_version.matches?
    assert_equal false, major_version.matches?
  end

  test "a missing version fails" do
    missing = PullRequestVersion.new(pull_request_number: 49, candidate_version: nil)
    blank = PullRequestVersion.new(pull_request_number: " ", candidate_version: "0.49.0")

    assert_equal false, missing.matches?
    assert_equal false, blank.matches?
  end
end
