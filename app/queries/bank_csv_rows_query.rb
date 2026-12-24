class BankCsvRowsQuery
  def initialize(csv:)
    @csv = csv
  end

  def read_rows
    parser = CSV.new(@csv, headers: true)
    parser.map do |csv_row|
      date_text = csv_row["Date"]
      {
        line_number: parser.lineno,
        occurred_on: parse_occurred_on(date_text),
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
    end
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
