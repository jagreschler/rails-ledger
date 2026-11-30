class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, dependent: :destroy

  validates :name, presence: true

  def label
    "#{name} (#{id})"
  end

  def created_on
    created_at.strftime("%b %-d, %Y")
  end

  def balance_cents
    AccountBalanceCache.new(self).read
  end

  def newest_entries
    entries.order(created_at: :desc)
  end
end
