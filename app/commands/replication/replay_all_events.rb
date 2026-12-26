class Replication::ReplayAllEvents
  def self.call(name:)
    new(name: name).call
  end

  def initialize(name:)
    @name = name
  end

  def call
    ReplicaImport.delete_all
    ReplicaEntry.delete_all
    ReplicaAccount.delete_all
    ReplicaUser.delete_all
    position = EventSubscriberPosition.find_by(name: @name)
    if position.present?
      position.destroy!
    end
    Replication::ReplayNewEvents.call(name: @name)
  end
end
