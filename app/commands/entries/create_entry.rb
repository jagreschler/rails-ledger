class Entries::CreateEntry
  def self.call(account:, description:, amount:, occurred_on: nil)
    new(
      account: account,
      description: description,
      amount: amount,
      occurred_on: occurred_on
    ).call
  end

  def initialize(account:, description:, amount:, occurred_on: nil)
    @account = account
    @description = description
    @amount = amount
    @occurred_on = occurred_on
  end

  def call
    entry = Entries::PersistEntry.call(
      account: @account,
      description: @description,
      amount: @amount,
      occurred_on: @occurred_on
    )
    publisher = DomainEventPublisher.new
    publisher.publish(DomainEvent::EVENT_ENTRY_CREATED, entry: entry)
    entry
  end
end
