class Entries::ImportBankCsv
  class Refused < StandardError; end

  def self.call(account:, csv:)
    new(account: account, csv: csv).call
  end

  def initialize(account:, csv:)
    @account = account
    @csv = csv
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

    loader = BankCsvLoader.new(account: @account, rows: rows)
    loader.load
  rescue CSV::MalformedCSVError
    raise Refused, "The file is not a valid UTF-8 CSV."
  end
end
