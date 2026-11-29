module AccountsHelper
  def show_empty_accounts_message?
    accounts.blank?
  end

  def show_account_list?
    accounts.present?
  end

  def show_account_errors?(account)
    account.errors.present?
  end

  def show_empty_entries_message?
    entries.blank?
  end

  def show_entry_list?
    entries.present?
  end

  def account_balance_in_dollars(account)
    cents_in_dollars(account.balance_cents)
  end

  def entry_amount_in_dollars(entry)
    cents_in_dollars(entry.amount_cents)
  end

  private
    def accounts
      @accounts
    end

    def entries
      @entries
    end

    def cents_in_dollars(cents)
      dollars = cents.to_d / 100
      number_to_currency(dollars)
    end
end
