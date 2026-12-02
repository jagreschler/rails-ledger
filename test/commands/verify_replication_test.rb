require "test_helper"

class VerifyReplicationTest < ActiveSupport::TestCase
  test "verify reports a replica row that was changed" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "check@example.com", password: "password")
    ReplayAllEvents.call(name: "full_replay_verify")
    replica_user = ReplicaUser.find(user.id)
    replica_user.email_address = "changed@example.com"
    replica_user.save!(validate: false)

    mismatches = VerifyReplication.call

    assert_equal 1, mismatches.size
    mismatch = mismatches.first
    assert_includes mismatch, user.email_address
    assert_includes mismatch, "changed@example.com"
  end

  private
    def reset_primary_rows
      Entry.delete_all
      Account.delete_all
      Session.delete_all
      DomainSnapshot.delete_all
      DomainEvent.delete_all
      User.delete_all
    end
end
