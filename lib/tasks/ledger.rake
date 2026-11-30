namespace :ledger do
  desc "Record a balance snapshot for an account stream"
  task :snapshot, [ :user_id, :stream_id ] => :environment do |_task, args|
    user = User.find(args[:user_id])
    stream_id = args[:stream_id]
    event_store = DomainEventStore.new(user: user)
    snapshot_store = DomainSnapshotStore.new(user: user)
    projection = AccountBalanceProjection.new(event_store: event_store, snapshot_store: snapshot_store)
    AccountBalanceCheckpoint.new(event_store: event_store, snapshot_store: snapshot_store, projection: projection).persist(stream_id)
  end

  desc "Print an account balance rebuilt from its events"
  task :balance, [ :user_id, :stream_id ] => :environment do |_task, args|
    user = User.find(args[:user_id])
    event_store = DomainEventStore.new(user: user)
    projection = AccountBalanceProjection.new(
      event_store: event_store,
      snapshot_store: DomainSnapshotStore.new(user: user)
    )
    puts projection.balance_cents(args[:stream_id])
  end
end
