require "test_helper"
require "rubocop"
require_relative "../../../../lib/rubocop/cop/ledger/no_bang_negation"

class NoBangNegationTest < ActiveSupport::TestCase
  test "unary bang negation is flagged" do
    offenses = offenses_for("start if !ready")

    assert_equal [ "Use == false, .nil?, .blank?, or a positive check instead of !" ], messages(offenses)
  end

  test "if with == false is allowed" do
    offenses = offenses_for("start if ready == false")

    assert_equal [], messages(offenses)
  end

  test "not-equal is allowed" do
    offenses = offenses_for("ready != done")

    assert_equal [], messages(offenses)
  end

  test "match failure is allowed" do
    offenses = offenses_for("name !~ pattern")

    assert_equal [], messages(offenses)
  end

  test "a bang method is allowed" do
    offenses = offenses_for("record.save!")

    assert_equal [], messages(offenses)
  end

  private
    def offenses_for(source)
      config = RuboCop::Config.new(
        { "Ledger/NoBangNegation" => { "Enabled" => true } },
        "/"
      )
      team = RuboCop::Cop::Team.mobilize(
        [ RuboCop::Cop::Ledger::NoBangNegation ],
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
