namespace :events do
  desc "Apply domain events after the stored subscriber position"
  task replay_new: :environment do
    ReplayNewEvents.call(name: "read_replica")
  end

  desc "Clear the replica projections and apply every domain event"
  task replay_all: :environment do
    ReplayAllEvents.call(name: "read_replica")
  end
end
