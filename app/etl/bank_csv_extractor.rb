class BankCsvRowsQuery
  def initialize(csv:)
    @csv = csv
  end

  def read_rows
    parser = CSV.new(@csv, headers: true)
    rows = []
    parser.each do |csv_row|
      values = csv_row.fields
      if values.none?
        next
      end

      date_text = csv_row["Date"]
      rows << {
        row_number: parser.lineno,
        occurred_on: parse_occurred_on(date_text),
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
    end
    rows
  end

  private
    def parse_occurred_on(date_text)
      if date_text.blank?
        return nil
      end

      Date.iso8601(date_text)
    rescue Date::Error
      nil
    end
end
