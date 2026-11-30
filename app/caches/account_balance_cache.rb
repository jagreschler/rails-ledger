class AccountBalanceCache
  def initialize(account)
    @account = account
  end

  def read
    Rails.cache.fetch(cache_key) do
      @account.entries.sum(:amount_cents)
    end
  end

  def expire
    Rails.cache.delete(cache_key)
  end

  private
    def cache_key
      "accounts/#{@account.id}/balance_cents"
    end
end
