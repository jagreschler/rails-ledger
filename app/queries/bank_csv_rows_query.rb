require "csv"

class BankCsvRowsQuery
  def initialize(csv:)
    @csv = csv
  end

  def read_rows
    parsed_csv = CSV.parse(@csv, headers: true)
    parsed_csv.map do |csv_row|
      {
        occurred_on: Date.iso8601(csv_row["Date"]),
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
    end
  end
end
