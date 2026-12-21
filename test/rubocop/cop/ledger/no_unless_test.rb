require "test_helper"
require "rubocop"
require_relative "../../../../lib/rubocop/cop/ledger/no_unless"

class NoUnlessTest < ActiveSupport::TestCase
  test "block unless is flagged" do
    source = <<~RUBY
      unless ready
        start
      end
    RUBY
    offenses = offenses_for(source)

    assert_equal [ "Use if ... == false or a positive if condition instead of unless" ], messages(offenses)
  end

  test "modifier unless is flagged" do
    offenses = offenses_for("start unless ready")

    assert_equal [ "Use if ... == false or a positive if condition instead of unless" ], messages(offenses)
  end

  test "if with == false is allowed" do
    source = <<~RUBY
      if ready == false
        start
      end
    RUBY
    offenses = offenses_for(source)

    assert_equal [], messages(offenses)
  end

  test "a positive if is allowed" do
    source = <<~RUBY
      if ready
        start
      end
    RUBY
    offenses = offenses_for(source)

    assert_equal [], messages(offenses)
  end

  private
    def offenses_for(source)
      config = RuboCop::Config.new(
        { "Ledger/NoUnless" => { "Enabled" => true } },
        "/"
      )
      team = RuboCop::Cop::Team.mobilize(
        [ RuboCop::Cop::Ledger::NoUnless ],
        config,
        raise_error: true
      )
      processed = RuboCop::ProcessedSource.new(source, 4.0)
      report = team.investigate(processed)
      report.offenses
    end

    def messages(offenses)
      offenses.map(&:message)
    end
end
