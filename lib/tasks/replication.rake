namespace :replication do
  desc "Compare primary users, accounts, and entries to the replica"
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
