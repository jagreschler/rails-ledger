require "test_helper"

class LedgerEventsTest < ActionDispatch::IntegrationTest
  test "a visitor who is not signed in cannot read the event feed" do
    get ledger_events_path

    assert_redirected_to new_session_path
  end

  test "the feed returns events after a timestamp in created_at then id order" do
    sign_in_as users(:one)
    store = LedgerEventStore.new(user: users(:one))
    first = nil
    second = nil

    travel_to Time.zone.parse("2026-11-30 12:00:00") do
      store.append(
        stream_id: "checking",
        stream_type: LedgerEvent::STREAM_ACCOUNT,
        event_type: LedgerEvent::EVENT_DEPOSITED,
        payload: { amount_cents: 10 }
      )
    end

    travel_to Time.zone.parse("2026-11-30 15:00:00") do
      first = store.append(
        stream_id: "checking",
        stream_type: LedgerEvent::STREAM_ACCOUNT,
        event_type: LedgerEvent::EVENT_DEPOSITED,
        payload: { amount_cents: 20 }
      )
      second = store.append(
        stream_id: "checking",
        stream_type: LedgerEvent::STREAM_ACCOUNT,
        event_type: LedgerEvent::EVENT_WITHDRAWN,
        payload: { amount_cents: 5 }
      )
    end

    assert_equal first.created_at, second.created_at

    get ledger_events_path, params: { after: "2026-11-30T12:00:00Z" }, as: :json

    assert_response :success
    ids = JSON.parse(response.body).map { |row| row["id"] }
    assert_equal [ first.id, second.id ], ids
  end

  test "the feed can be limited to one event type" do
    sign_in_as users(:one)
    store = LedgerEventStore.new(user: users(:one))
    store.append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )
    store.append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_WITHDRAWN,
      payload: { amount_cents: 4 }
    )

    get ledger_events_path, params: { event_type: LedgerEvent::EVENT_WITHDRAWN }, as: :json

    types = JSON.parse(response.body).map { |row| row["event_type"] }
    assert_equal [ LedgerEvent::EVENT_WITHDRAWN ], types
  end

  test "the feed can be limited to one stream type" do
    sign_in_as users(:one)
    store = LedgerEventStore.new(user: users(:one))
    store.append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )
    store.append(
      stream_id: "9",
      stream_type: "entry",
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )

    get ledger_events_path, params: { stream_type: "entry" }, as: :json

    stream_types = JSON.parse(response.body).map { |row| row["stream_type"] }
    assert_equal [ "entry" ], stream_types
  end

  test "the feed hides another user's events" do
    sign_in_as users(:one)
    LedgerEventStore.new(user: users(:one)).append(
      stream_id: "checking",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 10 }
    )
    LedgerEventStore.new(user: users(:two)).append(
      stream_id: "savings",
      stream_type: LedgerEvent::STREAM_ACCOUNT,
      event_type: LedgerEvent::EVENT_DEPOSITED,
      payload: { amount_cents: 99 }
    )

    get ledger_events_path, as: :json

    amounts = JSON.parse(response.body).map { |row| row["payload"]["amount_cents"] }
    assert_equal [ 10 ], amounts
  end
end
