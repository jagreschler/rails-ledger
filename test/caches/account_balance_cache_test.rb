require "test_helper"

class AccountBalanceCacheTest < ActiveSupport::TestCase
  test "read serves the summed balance from the cache until expire" do
    with_memory_cache do
      account = accounts(:checking)
      cache = AccountBalanceCache.new(account)
      entry = account.entries.create!(description: "Paycheck", amount: "8.00", stream_id: SecureRandom.uuid)
      summed_cents = account.entries.sum(:amount_cents)

      assert_equal summed_cents, cache.read
      assert_no_queries { cache.read }

      entry.update_column(:amount_cents, entry.amount_cents + 250)
      assert_equal summed_cents, cache.read

      cache.expire

      assert_equal account.entries.sum(:amount_cents), cache.read
    end
  end
end
