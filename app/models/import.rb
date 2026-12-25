class Import < ApplicationRecord
  belongs_to :account

  validates :stream_id, presence: true
  validates :filename, presence: true
  validates :created_entries_count, presence: true
  validates :imported_at, presence: true
end
