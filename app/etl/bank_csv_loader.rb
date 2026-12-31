class BankCsvLoader
  def initialize(account:, rows:, import_stream_id:)
    @account = account
    @rows = rows
    @import_stream_id = import_stream_id
  end

  def load
    created_entries = []
    Account.transaction do
      locked_account = Account.lock.find(@account.id)
      created_entries = create_missing_entries(locked_account)
    end
    created_entries
  end

  private
    def create_missing_entries(account)
      counts = existing_counts(account)
      created_entries = []
      @rows.each do |row|
        key = [ row[:occurred_on], row[:description], row[:amount_cents] ]
        remaining_count = counts[key]
        if remaining_count > 0
          counts[key] = remaining_count - 1
        else
          entry = Entries::CreateImportedEntry.call(
            account: account,
            description: row[:description],
            amount: row[:amount],
            occurred_on: row[:occurred_on],
            import_stream_id: @import_stream_id
          )
          created_entries << entry
        end
      end
      created_entries
    end

    def existing_counts(account)
      dates = @rows.map { |row| row[:occurred_on] }
      existing_entries = account.entries.where(occurred_on: dates)
      counts = Hash.new(0)
      existing_entries.each do |entry|
        key = [ entry.occurred_on, entry.description, entry.amount_cents ]
        counts[key] = counts[key] + 1
      end
      counts
    end
end
