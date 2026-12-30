namespace :replication do
  desc "Apply domain events after the stored subscriber position"
  task replay_new: :environment do
    Replication::ReplayNewEvents.call(name: ReplicaSyncJob::SUBSCRIBER_NAME)
  end

  desc "Clear the replica projections and apply every domain event"
  task replay_all: :environment do
    Replication::ReplayAllEvents.call(name: ReplicaSyncJob::SUBSCRIBER_NAME)
  end

  desc "Compare primary users, accounts, entries, and imports to the replica"
  task verify: :environment do
    mismatches = Replication::VerifyReplication.call
    if mismatches.empty?
      puts "Replica matches primary"
    else
      mismatches.each do |mismatch|
        puts mismatch
      end
      exit 1
    end
  end
end
