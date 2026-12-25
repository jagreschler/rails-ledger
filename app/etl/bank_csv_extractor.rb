class BankCsvExtractor
  def initialize(csv:)
    @csv = csv
  end

  def extract
    parser = CSV.new(@csv, headers: true)
    rows = []
    parser.each do |csv_row|
      values = csv_row.fields
      if values.none?
        next
      end

      rows << {
        row_number: parser.lineno,
        date: csv_row["Date"],
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
    end
    rows
  end
end
