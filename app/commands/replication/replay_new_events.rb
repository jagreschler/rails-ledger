class Replication::ReplayNewEvents
  def self.call(name:)
    new(name: name).call
  end

  def initialize(name:)
    @name = name
  end

  def call
    position = EventSubscriberPosition.find_or_create_by!(name: @name)

    events_since_last_replay = DomainEvent.where("id > ?", position.last_event_id).order(:id)

    events_since_last_replay.each do |domain_event|
      EventSubscriberPosition.transaction do
        projections.each do |projection|
          projection.apply(domain_event)
        end
        position.update!(last_event_id: domain_event.id)
      end
    end

    position
  end

  private
    def projections
      [
        UserProjection.new(record: ReplicaUser),
        AccountProjection.new(record: ReplicaAccount),
        EntryProjection.new(record: ReplicaEntry),
        ImportProjection.new(record: ReplicaImport)
      ]
    end
end
