class BankCsvExtractor
  REQUIRED_HEADERS = %w[Date Description Amount].freeze

  class MissingHeader < StandardError; end

  def initialize(csv:)
    @csv = csv
  end

  def extract
    parser = CSV.new(@csv, headers: true)
    rows = read_rows(parser)
    ensure_required_headers(parser)
    rows
  end

  private
    def read_rows(parser)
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

    def ensure_required_headers(parser)
      headers = parser.headers
      if required_headers_present?(headers) == false
        raise MissingHeader
      end
    end

    def required_headers_present?(headers)
      if headers.is_a?(Array) == false
        return false
      end

      missing_headers = REQUIRED_HEADERS - headers
      missing_headers.blank?
    end
end
