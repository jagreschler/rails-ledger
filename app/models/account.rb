class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, dependent: :destroy

  validates :name, presence: true

  def balance_cents
    AccountBalanceCache.new(self).read
  end

  def grouped_entries
    saved_entries = entries.select { |entry| entry.persisted? }
    ids_by_stream_id = map_ids_by_stream_id(saved_entries)
    saved_entries.sort_by do |entry|
      group_id = find_group_id(entry, ids_by_stream_id)
      [ -group_id, -entry.id ]
    end
  end

  private
    def map_ids_by_stream_id(saved_entries)
      ids_by_stream_id = {}
      saved_entries.each do |entry|
        ids_by_stream_id[entry.stream_id] = entry.id
      end
      ids_by_stream_id
    end

    def find_group_id(entry, ids_by_stream_id)
      original_stream_id = entry.reversal_of_stream_id
      if original_stream_id.blank?
        entry.id
      else
        ids_by_stream_id[original_stream_id]
      end
    end
end
