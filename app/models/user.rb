class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :accounts, dependent: :destroy

  normalizes :email_address, with: ->(email_address) {
    if email_address.nil?
      nil
    else
      email_address.strip.downcase
    end
  }

  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
