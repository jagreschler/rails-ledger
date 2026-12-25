class BankCsvTransformer
  def initialize(rows:)
    @rows = rows
  end

  def transform
    prepared_rows.map { |prepared| prepared[:row] }
  end

  def problems
    prepared_rows.flat_map { |prepared| prepared[:problems] }
  end

  private
    def prepared_rows
      if @prepared_rows.nil?
        @prepared_rows = build_prepared_rows
      end
      @prepared_rows
    end

    def build_prepared_rows
      @rows.map { |raw_row| prepare_row(raw_row) }
    end

    def prepare_row(raw_row)
      occurred_on = parse_occurred_on(raw_row[:date])
      draft = draft_entry(raw_row)
      row = {
        row_number: raw_row[:row_number],
        occurred_on: occurred_on,
        description: raw_row[:description],
        amount: raw_row[:amount],
        amount_cents: draft.amount_cents
      }
      { row: row, problems: row_problems(raw_row, occurred_on, draft) }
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
