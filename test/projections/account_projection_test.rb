require "test_helper"

class AccountProjectionTest < ActiveSupport::TestCase
  test "account.created builds the account row and another stream does not" do
    user = users(:one)
    domain_event = DomainEvent.new(
      stream_id: "account-stream",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: {
        "id" => 9_000_301,
        "user_id" => user.id,
        "name" => "Checking"
      }
    )
    other_event = DomainEvent.new(
      stream_id: "person-stream",
      stream_type: DomainEvent::STREAM_USER,
      event_type: DomainEvent::EVENT_USER_CREATED,
      payload: {}
    )

    projection = AccountProjection.new
    account = projection.apply(domain_event)

    assert_equal 9_000_301, account.id
    assert_equal "account-stream", account.stream_id
    assert_equal user.id, account.user_id
    assert_equal "Checking", account.name

    assert_no_difference -> { Account.count } do
      other_projection = AccountProjection.new
      other_projection.apply(other_event)
    end
  end

  test "account.renamed and account.closed update the rebuilt row" do
    user = users(:one)
    created_event = DomainEvent.new(
      stream_id: "renamed-account-stream",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
      payload: {
        "id" => 9_000_302,
        "user_id" => user.id,
        "name" => "Checking"
      }
    )
    renamed_event = DomainEvent.new(
      stream_id: "renamed-account-stream",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_RENAMED,
      payload: { "name" => "Savings" }
    )
    closed_at = Time.zone.parse("2026-12-24 15:04:05")
    closed_event = DomainEvent.new(
      stream_id: "renamed-account-stream",
      stream_type: DomainEvent::STREAM_ACCOUNT,
      event_type: DomainEvent::EVENT_ACCOUNT_CLOSED,
      payload: { "closed_at" => closed_at.iso8601 }
    )

    projection = AccountProjection.new
    projection.apply(created_event)
    projection.apply(renamed_event)
    account = projection.apply(closed_event)

    assert_equal "Savings", account.name
    assert_equal closed_at, account.closed_at
  end
end
