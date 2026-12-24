require "csv"

class BankCsvRowsQuery
  def initialize(csv:)
    @csv = csv
  end

  def read_rows
    parsed_csv = CSV.parse(@csv, headers: true)
    rows = []
    parsed_csv.each do |csv_row|
      row = {
        occurred_on: Date.iso8601(csv_row["Date"]),
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
      rows << row
    end
    rows
  end
end
