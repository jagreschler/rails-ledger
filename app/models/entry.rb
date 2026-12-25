class Entry < ApplicationRecord
  belongs_to :account

  attribute :amount, :string

  before_validation :assign_amount_cents

  validates :description, presence: true
  validate :validate_amount

  after_create_commit :publish_created

  private
    def publish_created
      ActiveSupport::Notifications.instrument(DomainEvent::EVENT_ENTRY_CREATED, entry: self)
    end

    def assign_amount_cents
      normalized_amount = amount.to_s.strip

      if normalized_amount.blank?
        return
      end

      parsed_dollars = BigDecimal(normalized_amount)
      cents = (parsed_dollars * 100).round
      self.amount_cents = cents.to_i
    rescue ArgumentError, FloatDomainError
      self.amount_cents = nil
    end

    def validate_amount
      if amount.blank? && amount_cents.nil?
        errors.add(:amount, :blank)
        return
      end

      if amount.present? && amount_cents.nil?
        errors.add(:amount, :not_a_number)
      end
    end
end
