require "test_helper"

class EntryTest < ActiveSupport::TestCase
  test "NaN and Infinity are not a number" do
    nan_entry = Entry.new
    nan_entry.description = "Mystery"
    nan_entry.amount = "NaN"

    infinity_entry = Entry.new
    infinity_entry.description = "Mystery"
    infinity_entry.amount = "Infinity"

    assert_equal false, nan_entry.valid?
    assert_includes nan_entry.errors[:amount], "is not a number"
    assert_equal false, infinity_entry.valid?
    assert_includes infinity_entry.errors[:amount], "is not a number"
  end
end
