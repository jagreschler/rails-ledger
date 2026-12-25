class BankCsvTransformer
  def initialize(rows:)
    @rows = rows
  end

  def transform
    rows = []
    prepared_rows.each do |prepared|
      rows << prepared[:row]
    end
    rows
  end

  def problems
    messages = []
    prepared_rows.each do |prepared|
      row_problems = prepared[:problems]
      row_problems.each do |message|
        messages << message
      end
    end
    messages
  end

  private
    def prepared_rows
      if @prepared_rows.nil?
        @prepared_rows = build_prepared_rows
      end
      @prepared_rows
    end

    def build_prepared_rows
      prepared = []
      @rows.each do |raw_row|
        occurred_on = parse_occurred_on(raw_row[:date])
        draft = draft_entry(raw_row)
        row = {
          row_number: raw_row[:row_number],
          occurred_on: occurred_on,
          description: raw_row[:description],
          amount: raw_row[:amount],
          amount_cents: draft.amount_cents
        }
        prepared << { row: row, problems: row_problems(raw_row, occurred_on, draft) }
      end
      prepared
    end

    def row_problems(raw_row, occurred_on, draft)
      messages = []
      row_number = raw_row[:row_number]
      if occurred_on.nil?
        messages << "Row #{row_number}: date is missing or not an ISO date"
      end

      draft.errors.each do |error|
        if error.attribute == :description || error.attribute == :amount
          messages << "Row #{row_number}: #{error.full_message}"
        end
      end
      messages
    end

    def draft_entry(raw_row)
      entry = Entry.new
      entry.description = raw_row[:description]
      entry.amount = raw_row[:amount]
      entry.valid?
      entry
    end

    def parse_occurred_on(date_text)
      if date_text.blank?
        return nil
      end

      Date.iso8601(date_text)
    rescue Date::Error
      nil
    end
end
