class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, dependent: :destroy
  has_many :imports, dependent: :destroy

  validates :name, presence: true

  def balance_cents
    balance_cache = AccountBalanceCache.new(self)
    balance_cache.read
  end

  def recent_imports
    newest_imports = imports.order(imported_at: :desc, id: :desc)
    newest_imports
  end

  def grouped_entries
    saved_entries = entries.select { |entry| entry.persisted? }
    ids_by_stream_id = map_ids_by_stream_id(saved_entries)
    collect_entry_groups(saved_entries, ids_by_stream_id)
  end

  def running_balances(entry_groups)
    oldest_first = entry_groups.reverse
    running_cents = 0
    balances_oldest_first = []

    oldest_first.each do |group|
      running_cents = add_group_amounts(running_cents, group)
      balances_oldest_first << running_cents
    end

    balances_oldest_first.reverse
  end

  private
    def collect_entry_groups(saved_entries, ids_by_stream_id)
      members_by_group_id = {}
      saved_entries.each do |entry|
        group_id = find_group_id(entry, ids_by_stream_id)
        members = members_by_group_id[group_id]
        if members.nil?
          members = []
          members_by_group_id[group_id] = members
        end
        members << entry
      end

      group_ids = members_by_group_id.keys
      ordered_ids = group_ids.sort { |left_id, right_id| right_id <=> left_id }
      groups = []
      ordered_ids.each do |group_id|
        members = members_by_group_id[group_id]
        ordered_members = members.sort_by { |entry| -entry.id }
        groups << ordered_members
      end
      groups
    end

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

    def add_group_amounts(running_cents, group)
      group.each do |entry|
        running_cents = running_cents + entry.amount_cents
      end
      running_cents
    end
end
