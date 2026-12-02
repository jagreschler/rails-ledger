require "test_helper"

class ReplayAllEventsTest < ActiveSupport::TestCase
  test "replay all rebuilds a drifted replica so it matches the primary" do
    reset_primary_rows
    user = Users::CreateUser.call(email_address: "replay@example.com", password: "password")
    account = Accounts::CreateAccount.call(user: user, name: "Checking")
    Entries::CreateEntry.call(account: account, description: "Paycheck", amount: "12.50")
    events = DomainEvent.order(:id)
    latest_event = events.last
    EventSubscriberPosition.create!(name: "full_replay", last_event_id: latest_event.id)
    ReplicaUser.create!(
      id: user.id,
      email_address: "stale@example.com",
      password_digest: "stale",
      stream_id: "stale-stream"
    )

    ReplayAllEvents.call(name: "full_replay")

    assert_equal [], VerifyReplication.call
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
