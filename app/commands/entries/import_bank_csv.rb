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
      loader = BankCsvLoader.new(account: @account, rows: rows)
      created_entries = loader.load
      record_import(created_entries)
      created_entries
    end
  rescue CSV::MalformedCSVError
    raise Refused, "The file is not a valid UTF-8 CSV."
  end

  private
    def record_import(created_entries)
      stream_id = SecureRandom.uuid
      imported_at = Time.current
      created_entries_count = created_entries.size
      import = Import.new(
        account: @account,
        stream_id: stream_id,
        filename: @filename,
        created_entries_count: created_entries_count,
        imported_at: imported_at
      )
      import.save!
      payload = {
        "id" => import.id,
        "account_id" => @account.id,
        "filename" => import.filename,
        "created_entries_count" => import.created_entries_count,
        "imported_at" => imported_at.iso8601(6)
      }
      user = @account.user
      store = DomainEventStore.new(user: user)
      store.append(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_BANK_CSV,
        event_type: DomainEvent::EVENT_BANK_CSV_IMPORTED,
        payload: payload
      )
    end
end
