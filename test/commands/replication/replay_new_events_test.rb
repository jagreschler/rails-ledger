require "test_helper"

class ReplayNewEventsTest < ActiveSupport::TestCase
  test "it applies events after the stored position and advances it" do
    earlier_event = user_created_event(
      stream_id: "already-applied",
      email_address: "already@example.com",
      user_id: 9_000_011,
      created_at: Time.zone.parse("2026-11-30 10:00:00")
    )
    later_event = user_created_event(
      stream_id: "not-yet-applied",
      email_address: "later@example.com",
      user_id: 9_000_012,
      created_at: Time.zone.parse("2026-11-30 11:00:00")
    )
    EventSubscriberPosition.create!(name: "read_replica", last_event_id: earlier_event.id)

    Replication::ReplayNewEvents.call(name: "read_replica")

    assert_nil User.find_by(email_address: "already@example.com")
    assert_nil User.find_by(email_address: "later@example.com")
    later_user = ReplicaUser.find_by(email_address: "later@example.com")
    assert later_user.present?
    assert_equal 9_000_012, later_user.id
    assert_equal later_event.id, EventSubscriberPosition.find_by!(name: "read_replica").last_event_id
  end

  test "a second run applies nothing" do
    user_created_event(
      stream_id: "once",
      email_address: "once@example.com",
      user_id: 9_000_021,
      created_at: Time.zone.parse("2026-11-30 10:00:00")
    )

    Replication::ReplayNewEvents.call(name: "read_replica")
    user = ReplicaUser.find_by!(email_address: "once@example.com")
    user.update_columns(email_address: "edited@example.com")
    position = EventSubscriberPosition.find_by!(name: "read_replica").last_event_id

    assert_no_difference -> { ReplicaUser.count } do
      Replication::ReplayNewEvents.call(name: "read_replica")
    end

    assert_equal "edited@example.com", user.reload.email_address
    assert_equal position, EventSubscriberPosition.find_by!(name: "read_replica").last_event_id
  end

  test "it processes events in id order" do
    created_event = user_created_event(
      stream_id: "ordered",
      email_address: "first@example.com",
      user_id: 9_000_031,
      created_at: Time.zone.parse("2026-11-30 12:00:00")
    )
    DomainEvent.create!(
      stream_id: "ordered",
      stream_type: DomainEvent::STREAM_USER,
      event_type: DomainEvent::EVENT_USER_EMAIL_CHANGED,
      payload: { "email_address" => "second@example.com" },
      sequence: 2,
      created_at: Time.zone.parse("2026-11-30 09:00:00"),
      updated_at: Time.zone.parse("2026-11-30 09:00:00")
    )
    assert created_event.id < DomainEvent.where(stream_id: "ordered").maximum(:id)

    Replication::ReplayNewEvents.call(name: "read_replica")

    user = ReplicaUser.find_by!(stream_id: "ordered")
    assert_equal "second@example.com", user.email_address
    assert_equal 9_000_031, user.id
  end

  test "replaying an account event lands the account on the replica and a user event does not" do
    user_event = user_created_event(
      stream_id: "person-stream",
      email_address: "person@example.com",
      user_id: 9_000_051,
      created_at: Time.zone.parse("2026-11-30 10:00:00")
    )
    DomainEvent.create!(
      user: users(:one),
      stream_id: "account-stream",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: {
        "id" => 9_000_061,
        "name" => "Emergency fund",
        "user_id" => users(:one).id
      },
      sequence: 1,
      created_at: Time.zone.parse("2026-11-30 11:00:00"),
      updated_at: Time.zone.parse("2026-11-30 11:00:00")
    )

    Replication::ReplayNewEvents.call(name: "read_replica")

    account = ReplicaAccount.find_by(stream_id: "account-stream")
    assert account.present?
    assert_equal "Emergency fund", account.name
    assert_equal 9_000_061, account.id
    assert_equal users(:one).id, account.user_id
    assert_nil ReplicaAccount.find_by(stream_id: user_event.stream_id)
  end

  test "replaying an entry event lands the entry on the replica and an account event does not" do
    DomainEvent.create!(
      user: users(:one),
      stream_id: "entry-stream",
      stream_type: DomainEvent::STREAM_ENTRY,
      event_type: DomainEvent::EVENT_ENTRY_CREATED,
      payload: {
        "id" => 9_000_201,
        "description" => "Paycheck",
        "amount_cents" => 1250,
        "account_id" => accounts(:checking).id
      },
      sequence: 1,
      created_at: Time.zone.parse("2026-11-30 12:00:00"),
      updated_at: Time.zone.parse("2026-11-30 12:00:00")
    )

    Replication::ReplayNewEvents.call(name: "read_replica")

    entry = ReplicaEntry.find_by(stream_id: "entry-stream")
    assert entry.present?
    assert_equal "Paycheck", entry.description
    assert_equal 1250, entry.amount_cents
    assert_equal 9_000_201, entry.id
    assert_equal accounts(:checking).id, entry.account_id
    assert_nil ReplicaEntry.find_by(stream_id: "account-stream")
  end

  test "a failed projection does not advance the bookmark or keep a partial replica row" do
    domain_event = user_created_event(
      stream_id: "atomic-user",
      email_address: "atomic@example.com",
      user_id: 9_000_401,
      created_at: Time.zone.parse("2026-11-30 12:00:00")
    )
    position = EventSubscriberPosition.create!(name: "atomic_replay", last_event_id: 0)

    error = assert_raises(RuntimeError) do
      with_failing_account_projection do
        Replication::ReplayNewEvents.call(name: "atomic_replay")
      end
    end
    assert_equal "projection failed", error.message

    saved_position = position.reload
    assert_equal 0, saved_position.last_event_id
    assert_nil ReplicaUser.find_by(stream_id: domain_event.stream_id)
  end

  private
    def with_failing_account_projection
      AccountProjection.class_eval do
        alias_method :apply_before_failure, :apply
        def apply(_domain_event)
          raise "projection failed"
        end
      end
      yield
    ensure
      AccountProjection.class_eval do
        alias_method :apply, :apply_before_failure
        remove_method :apply_before_failure
      end
    end

    def user_created_event(stream_id:, email_address:, user_id:, created_at:)
      DomainEvent.create!(
        stream_id: stream_id,
        stream_type: DomainEvent::STREAM_USER,
        event_type: DomainEvent::EVENT_USER_CREATED,
        payload: {
          "id" => user_id,
          "email_address" => email_address,
          "password_digest" => "digest"
        },
        sequence: 1,
        created_at: created_at,
        updated_at: created_at
      )
    end
end
