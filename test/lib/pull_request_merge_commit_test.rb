require "test_helper"

class PullRequestMergeCommitTest < ActiveSupport::TestCase
  test "a merge commit yields its pull request number" do
    commit = PullRequestMergeCommit.new(subject: "Merge pull request #49 from jagreschler/LEDGER-49-pr-number-versioning")

    assert_equal 49, commit.find_number
  end

  test "a squash commit yields its pull request number" do
    commit = PullRequestMergeCommit.new(subject: "Set VERSION from the pull request number (#49)")

    assert_equal 49, commit.find_number
  end

  test "a squash suffix wins when the subject also looks like a merge" do
    commit = PullRequestMergeCommit.new(subject: "Merge pull request #4 from jagreschler/topic (#49)")

    assert_equal 49, commit.find_number
  end

  test "a commit that is not a pull request yields nothing" do
    commit = PullRequestMergeCommit.new(subject: "Bump VERSION to 0.47.0")

    assert_nil commit.find_number
  end
end
