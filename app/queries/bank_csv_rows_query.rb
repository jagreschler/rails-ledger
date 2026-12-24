class BankCsvRowsQuery
  def initialize(csv:)
    @csv = csv
  end

  def read_rows
    parser = CSV.new(@csv, headers: true, skip_blanks: true)
    line_numbers = data_row_line_numbers
    parser.map.with_index do |csv_row, index|
      date_text = csv_row["Date"]
      {
        line_number: line_numbers[index],
        occurred_on: parse_occurred_on(date_text),
        description: csv_row["Description"],
        amount: csv_row["Amount"]
      }
    end
  end

  private
    def data_row_line_numbers
      line_numbers = []
      file_lines = @csv.each_line
      line_number = 0
      file_lines.each do |line|
        line_number = line_number + 1
        if line_number == 1
          next
        end

        line_text = line.chomp
        if line_text.empty?
          next
        end

        line_numbers << line_number
      end
      line_numbers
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
