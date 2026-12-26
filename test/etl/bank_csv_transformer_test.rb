require "test_helper"

class BankCsvTransformerTest < ActiveSupport::TestCase
  test "it turns a raw row into a date, dollar amount and cents" do
    raw_rows = [
      { row_number: 2, date: "2026-11-15", description: "Paycheck", amount: "1250.00" }
    ]
    transformer = BankCsvTransformer.new(rows: raw_rows)

    rows = transformer.transform

    paycheck = rows.first
    assert_equal 2, paycheck[:row_number]
    assert_equal Date.new(2026, 11, 15), paycheck[:occurred_on]
    assert_equal "Paycheck", paycheck[:description]
    assert_equal "1250.00", paycheck[:amount]
    assert_equal 125_000, paycheck[:amount_cents]
  end

  test "a missing or invalid date comes back as nil" do
    raw_rows = [
      { row_number: 2, date: nil, description: "Paycheck", amount: "10.00" },
      { row_number: 3, date: "not-a-date", description: "Coffee", amount: "-1.00" }
    ]
    transformer = BankCsvTransformer.new(rows: raw_rows)

    rows = transformer.transform

    assert_nil rows.first[:occurred_on]
    assert_nil rows.last[:occurred_on]
  end

  test "problems lists every bad row with the same messages as import" do
    raw_rows = [
      { row_number: 3, date: "not-a-date", description: "Paycheck", amount: "10.00" },
      { row_number: 4, date: "2026-11-16", description: "", amount: "-4.50" },
      { row_number: 5, date: "2026-11-17", description: "Coffee", amount: "" },
      { row_number: 6, date: "2026-11-18", description: "Bus", amount: "abc" }
    ]
    transformer = BankCsvTransformer.new(rows: raw_rows)

    problems = transformer.problems

    assert_includes problems, "Row 3: date is missing or not an ISO date"
    assert_includes problems, "Row 4: Description can't be blank"
    assert_includes problems, "Row 5: Amount can't be blank"
    assert_includes problems, "Row 6: Amount is not a number"
  end
end
