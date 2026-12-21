namespace :ledger do
  desc "Record a balance snapshot for an account stream"
  task :snapshot, [ :user_id, :account_stream_id ] => :environment do |_task, args|
    user = User.find(args[:user_id])
    account_stream_id = args[:account_stream_id]
    checkpoint = AccountBalanceCheckpoint.for_user(user)
    checkpoint.persist(account_stream_id)
  end
end
