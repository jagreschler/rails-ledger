class Entries::ImportBankCsv
  class Refused < StandardError; end

  def self.call(account:, csv:)
    new(account: account, csv: csv).call
  end

  def initialize(account:, csv:)
    @account = account
    @csv = csv
  end

  def call
    rows = read_rows
    problems = row_problems(rows)
    if problems.present?
      message = problems.join("\n")
      raise Refused, message
    end

    created_entries = []
    Account.transaction do
      locked_account = Account.lock.find(@account.id)
      created_entries = create_missing_entries(locked_account, rows)
    end
    created_entries
  end

  private
    def read_rows
      query = BankCsvRowsQuery.new(csv: @csv)
      query.read_rows
    end

    def row_problems(rows)
      problems = []
      rows.each do |row|
        messages = problem_messages(row)
        line_number = row[:line_number]
        messages.each do |message|
          problems << "Line #{line_number}: #{message}"
        end
      end
      problems
    end

    def problem_messages(row)
      messages = []
      if row[:occurred_on].nil?
        messages << "date is missing or not an ISO date"
      end

      draft = draft_entry(row)
      draft.errors.each do |error|
        if error.attribute == :description || error.attribute == :amount
          messages << error.full_message
        end
      end
      messages
    end

    def draft_entry(row)
      entry = Entry.new
      entry.description = row[:description]
      entry.amount = row[:amount]
      entry.valid?
      entry
    end

    def create_missing_entries(account, rows)
      counts = existing_counts(account, rows)
      created_entries = []
      rows.each do |row|
        draft = draft_entry(row)
        key = [ row[:occurred_on], row[:description], draft.amount_cents ]
        remaining = counts[key]
        if remaining.present? && remaining > 0
          counts[key] = remaining - 1
        else
          entry = Entries::CreateEntry.call(
            account: account,
            description: row[:description],
            amount: row[:amount],
            occurred_on: row[:occurred_on]
          )
          created_entries << entry
        end
      end
      created_entries
    end

    def existing_counts(account, rows)
      dates = rows.map { |row| row[:occurred_on] }
      existing_entries = account.entries.where(occurred_on: dates)
      counts = Hash.new(0)
      existing_entries.each do |entry|
        key = [ entry.occurred_on, entry.description, entry.amount_cents ]
        counts[key] = counts[key] + 1
      end
      counts
    end
end
