require "test_helper"

class VersionBumpTest < ActiveSupport::TestCase
  test "a higher version passes" do
    bump = VersionBump.new(current_version: "1.0.0", candidate_version: "1.0.1")

    assert_equal true, bump.higher?
  end

  test "an equal version fails" do
    bump = VersionBump.new(current_version: "1.0.0", candidate_version: "1.0.0")

    assert_equal false, bump.higher?
  end

  test "a lower version fails" do
    bump = VersionBump.new(current_version: "1.1.0", candidate_version: "1.0.0")

    assert_equal false, bump.higher?
  end

  test "a missing current version counts as 0.0.0" do
    missing_bump = VersionBump.new(current_version: nil, candidate_version: "1.0.0")
    blank_bump = VersionBump.new(current_version: "", candidate_version: "1.0.0")

    assert_equal true, missing_bump.higher?
    assert_equal true, blank_bump.higher?
  end
end
