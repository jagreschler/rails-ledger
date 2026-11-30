class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, dependent: :destroy

  validates :name, presence: true

  def balance_cents
    entries.sum(:amount_cents)
  end

  def load_newest_entries
    entries.order(created_at: :desc)
  end
end
