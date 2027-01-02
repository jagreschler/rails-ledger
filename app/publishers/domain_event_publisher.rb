class DomainEventPublisher
  def publish(event_type, payload)
    ActiveRecord.after_all_transactions_commit do
      ActiveSupport::Notifications.instrument(event_type, payload)
    end
  end
end
