class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, dependent: :destroy

  validates :name, presence: true

  def balance_cents
    AccountBalanceCache.new(self).read
  end

  def grouped_entries
    saved_entries = entries.select { |entry| entry.persisted? }
    saved_entries.sort_by { |entry| [ -(entry.reversal_of_id || entry.id), -entry.id ] }
  end
end
