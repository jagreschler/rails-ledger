namespace :events do
  desc "Apply domain events after the stored subscriber position"
  task replay_new: :environment do
    ReplayNewEvents.call(name: "read_replica")
  end
end
