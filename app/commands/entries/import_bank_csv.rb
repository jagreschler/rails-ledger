class Entries::ImportBankCsv
  class Refused < StandardError; end

  def self.call(account:, csv:, filename:)
    new(account: account, csv: csv, filename: filename).call
  end

  def initialize(account:, csv:, filename:)
    @account = account
    @csv = csv
    @filename = filename
  end

  def call
    extractor = BankCsvExtractor.new(csv: @csv)
    raw_rows = extractor.extract
    transformer = BankCsvTransformer.new(rows: raw_rows)
    rows = transformer.transform
    problems = transformer.problems
    if problems.present?
      message = problems.join("\n")
      raise Refused, message
    end

    Account.transaction do
      import_stream_id = SecureRandom.uuid
      loader = BankCsvLoader.new(account: @account, rows: rows, import_stream_id: import_stream_id)
      created_entries = loader.load
      created_entries_count = created_entries.size
      Imports::CreateImport.call(
        account: @account,
        filename: @filename,
        created_entries_count: created_entries_count,
        stream_id: import_stream_id
      )
      created_entries
    end
  rescue CSV::MalformedCSVError
    raise Refused, "The file is not a valid UTF-8 CSV."
  rescue BankCsvExtractor::MissingHeader
    raise Refused, "The file must start with the header Date,Description,Amount."
  end
end
