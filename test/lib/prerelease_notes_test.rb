require "test_helper"

class PrereleaseNotesTest < ActiveSupport::TestCase
  test "notes use the What this does and why section and the pull request link" do
    body = <<~BODY
      ### What this does and why

      Feature pull requests carry their number in VERSION.

      ### Generated vs hand-written

      Hand-written.
    BODY
    notes = PrereleaseNotes.new(
      body: body,
      title: "LEDGER-49 versioning",
      pull_request_url: "https://github.com/jagreschler/rails-ledger/pull/49"
    )

    rendered = notes.render

    assert_includes rendered, "Feature pull requests carry their number in VERSION."
    assert_not_includes rendered, "Hand-written."
    assert_includes rendered, "https://github.com/jagreschler/rails-ledger/pull/49"
  end

  test "a second-level heading is the same section" do
    body = <<~BODY
      ## What this does and why

      The footer shows the pull request version.

      ## Proof

      Tests passed.
    BODY
    notes = PrereleaseNotes.new(
      body: body,
      title: "Unused title",
      pull_request_url: "https://github.com/jagreschler/rails-ledger/pull/49"
    )

    rendered = notes.render

    assert_includes rendered, "The footer shows the pull request version."
    assert_not_includes rendered, "Tests passed."
    assert_not_includes rendered, "Unused title"
  end

  test "an empty section falls back to the pull request title" do
    body = "### What this does and why\n\n### Next\n\nLater."
    notes = PrereleaseNotes.new(
      body: body,
      title: "LEDGER-49 versioning",
      pull_request_url: "https://github.com/jagreschler/rails-ledger/pull/54"
    )

    rendered = notes.render

    assert_includes rendered, "LEDGER-49 versioning"
    assert_not_includes rendered, "Later."
  end

  test "a missing section falls back to the pull request title" do
    notes = PrereleaseNotes.new(
      body: "No heading here.",
      title: "LEDGER-49 versioning",
      pull_request_url: "https://github.com/jagreschler/rails-ledger/pull/49"
    )

    rendered = notes.render

    assert_includes rendered, "LEDGER-49 versioning"
    assert_includes rendered, "https://github.com/jagreschler/rails-ledger/pull/49"
  end
end
