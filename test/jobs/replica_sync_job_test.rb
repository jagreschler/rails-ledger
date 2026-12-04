require "test_helper"

class ReplicaSyncJobTest < ActiveJob::TestCase
  test "creating an entry copies it to the replica when the sync job runs" do
    account = accounts(:checking)

    entry = Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")

    primary_entry = Entry.find_by(stream_id: entry.stream_id)
    assert primary_entry.present?
    assert_equal "Paycheck", primary_entry.description
    assert_equal 1250, primary_entry.amount_cents

    replica_before_job = ReplicaEntry.find_by(stream_id: entry.stream_id)
    assert_nil replica_before_job

    perform_enqueued_jobs

    replica_entry = ReplicaEntry.find_by(stream_id: entry.stream_id)
    assert replica_entry.present?
    assert_equal entry.id, replica_entry.id
    assert_equal "Paycheck", replica_entry.description
    assert_equal 1250, replica_entry.amount_cents
    assert_equal account.id, replica_entry.account_id
  end

  test "a rolled back entry does not enqueue a replica sync" do
    account = accounts(:checking)

    assert_no_enqueued_jobs only: ReplicaSyncJob do
      Entry.transaction do
        Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
        raise ActiveRecord::Rollback
      end
    end

    replica_entry = ReplicaEntry.find_by(description: "Paycheck")
    assert_nil replica_entry
  end

  test "a second sync job stays blocked while the first holds read_replica" do
    previous_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :solid_queue

    ReplicaSyncJob.perform_later
    ReplicaSyncJob.perform_later

    sync_jobs = SolidQueue::Job.where(class_name: "ReplicaSyncJob").order(:id).to_a
    ready_job = sync_jobs.find(&:ready?)
    blocked_job = sync_jobs.find(&:blocked?)

    assert_equal 2, sync_jobs.length
    assert ready_job.present?
    assert blocked_job.present?
    assert_equal "ReplicaSyncJob/read_replica", ready_job.concurrency_key
    assert_equal "ReplicaSyncJob/read_replica", blocked_job.concurrency_key
  ensure
    ActiveJob::Base.queue_adapter = previous_adapter
  end
end
