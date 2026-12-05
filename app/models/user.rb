class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :accounts, dependent: :destroy

  normalizes :email_address, with: ->(email_address) { email_address.strip.downcase }

  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  def open_accounts
    accounts.where(closed_at: nil)
  end

  def guest?
    email_address == Users::FindOrCreateGuestUser::EMAIL_ADDRESS
  end
end
