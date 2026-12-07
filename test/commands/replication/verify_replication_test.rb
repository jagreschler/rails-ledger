require "test_helper"

class VerifyReplicationTest < ActiveSupport::TestCase
  test "verify reports a replica row that was changed" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "check@example.com", password: "password")
    Replication::ReplayAllEvents.call(name: "full_replay_verify")
    replica_user = ReplicaUser.find(user.id)
    replica_user.email_address = "changed@example.com"
    replica_user.save!(validate: false)

    mismatches = Replication::VerifyReplication.call

    assert_equal 1, mismatches.size
    mismatch = mismatches.first
    assert_includes mismatch, user.email_address
    assert_includes mismatch, "changed@example.com"
  end

  test "verify reports a replica row that is not on the primary" do
    reset_primary_rows
    Users::CreateUser.call(email_address: "kept@example.com", password: "password")
    Replication::ReplayAllEvents.call(name: "full_replay_extra")
    replica_user = ReplicaUser.create!(
      id: 9_000_501,
      email_address: "only-replica@example.com",
      password_digest: "digest",
      stream_id: "only-replica"
    )

    mismatches = Replication::VerifyReplication.call

    assert_equal [ "Replica User #{replica_user.id} is not on the primary" ], mismatches
  end
end
