class ReplayNewEvents
  def self.call(name:)
    new(name: name).call
  end

  def initialize(name:)
    @name = name
  end

  def call
    position = EventSubscriberPosition.find_or_create_by!(name: @name)

    DomainEvent.where("id > ?", position.last_event_id).order(:id).each do |domain_event|
      UserProjection.new(record: ReplicaUser).apply(domain_event)
      position.update!(last_event_id: domain_event.id)
    end

    position
  end
end
