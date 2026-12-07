class ReplicaSyncJob < ApplicationJob
  SUBSCRIBER_NAME = "read_replica"

  queue_as :default

  limits_concurrency to: 1, key: SUBSCRIBER_NAME, on_conflict: :block

  self.enqueue_after_transaction_commit = true

  def perform
    Replication::ReplayNewEvents.call(name: SUBSCRIBER_NAME)
  end
end
