class Import < ApplicationRecord
  belongs_to :account

  validates :stream_id, presence: true
  validates :filename, presence: true
  validates :created_entries_count, presence: true
  validates :imported_at, presence: true

  after_create_commit :publish_created

  private
    def publish_created
      ActiveSupport::Notifications.instrument(DomainEvent::EVENT_IMPORT_CREATED, import: self)
    end
end
