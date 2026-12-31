class Imports::CreateImport
  def self.call(account:, filename:, created_entries_count:, stream_id: SecureRandom.uuid)
    new(
      account: account,
      filename: filename,
      created_entries_count: created_entries_count,
      stream_id: stream_id
    ).call
  end

  def initialize(account:, filename:, created_entries_count:, stream_id:)
    @account = account
    @filename = filename
    @created_entries_count = created_entries_count
    @stream_id = stream_id
  end

  def call
    imported_at = Time.current
    import = @account.imports.new(
      stream_id: @stream_id,
      filename: @filename,
      created_entries_count: @created_entries_count,
      imported_at: imported_at
    )

    Import.transaction do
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
        stream_id: @stream_id,
        stream_type: DomainEvent::STREAM_IMPORT,
        event_type: DomainEvent::EVENT_IMPORT_CREATED,
        payload: payload
      )
      import
    end
    publish_created(import)
    import
  end

  private
    def publish_created(import)
      ActiveRecord.after_all_transactions_commit do
        ActiveSupport::Notifications.instrument(DomainEvent::EVENT_IMPORT_CREATED, import: import)
      end
    end
end
