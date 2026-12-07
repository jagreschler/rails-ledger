require "test_helper"

module Api
  class DomainEventsControllerTest < ActionDispatch::IntegrationTest
  API_TOKEN_FOR_TEST = "test-events-token"

  setup do
    @previous_api_token = ENV["API_TOKEN"]
    ENV["API_TOKEN"] = API_TOKEN_FOR_TEST
  end

  teardown do
    ENV["API_TOKEN"] = @previous_api_token
  end

  test "a request without the events token is unauthorized" do
    get api_domain_events_path
    assert_response :unauthorized
    assert_equal "no-store", response.headers["Cache-Control"]

    sign_in_as(users(:one))
    get api_domain_events_path
    assert_response :unauthorized
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "a request with the wrong token is unauthorized" do
    get api_domain_events_path, headers: { "Authorization" => "Bearer wrong-token" }
    assert_response :unauthorized

    same_length_token = "x" * API_TOKEN_FOR_TEST.length
    get api_domain_events_path, headers: { "Authorization" => "Bearer #{same_length_token}" }
    assert_response :unauthorized
  end

  test "a request is unauthorized when the events token is not configured" do
    ENV.delete("API_TOKEN")

    get api_domain_events_path, headers: authorization_header
    assert_response :unauthorized
  end

  test "an authorized request without a format extension is json" do
    get api_domain_events_path, headers: authorization_header

    assert_response :success
    assert_equal Mime[:json], request.format
    assert_equal "application/json", response.media_type
  end

  test "pages are ordered by id and a full page points at the next one" do
    DomainEvent.delete_all
    page_size = Api::DomainEventsController::PAGE_SIZE
    insert_domain_events(page_size * 2 + 1)

    get api_domain_events_path(page: 1), headers: authorization_header
    assert_response :success
    page_one = response.parsed_body
    page_one_ids = page_one["domain_events"].map { |event| event["id"] }

    assert_equal page_size, page_one_ids.size
    assert_equal page_one_ids.sort, page_one_ids
    assert_equal api_domain_events_path(page: 2), page_one["next_page"]
    assert_equal "max-age=31556952, private, immutable", response.headers["Cache-Control"]

    get api_domain_events_path(page: 2), headers: authorization_header
    assert_response :success
    page_two = response.parsed_body
    page_two_ids = page_two["domain_events"].map { |event| event["id"] }

    assert_equal page_size, page_two_ids.size
    assert_operator page_two_ids.first, :>, page_one_ids.last
    assert_equal api_domain_events_path(page: 3), page_two["next_page"]
    assert_equal "max-age=31556952, private, immutable", response.headers["Cache-Control"]

    get api_domain_events_path(page: 3), headers: authorization_header
    assert_response :success
    page_three = response.parsed_body

    assert_equal 1, page_three["domain_events"].size
    assert_nil page_three["next_page"]
    assert_equal "no-store", response.headers["Cache-Control"]

    get api_domain_events_path(after: page_one_ids.last), headers: authorization_header
    assert_response :success
    resumed = response.parsed_body
    resumed_ids = resumed["domain_events"].map { |event| event["id"] }

    assert_equal page_two_ids, resumed_ids
    assert_equal api_domain_events_path(after: page_two_ids.last), resumed["next_page"]
    assert_equal "max-age=31556952, private, immutable", response.headers["Cache-Control"]
  end

  test "a full page keeps its next page when nothing follows yet" do
    DomainEvent.delete_all
    page_size = Api::DomainEventsController::PAGE_SIZE
    insert_domain_events(page_size)

    get api_domain_events_path(page: 1), headers: authorization_header
    assert_response :success
    body = response.parsed_body

    assert_equal page_size, body["domain_events"].size
    assert_equal api_domain_events_path(page: 2), body["next_page"]
    assert_equal "max-age=31556952, private, immutable", response.headers["Cache-Control"]

    get api_domain_events_path(page: 2), headers: authorization_header
    assert_response :success
    assert_empty response.parsed_body["domain_events"]
    assert_nil response.parsed_body["next_page"]
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "the list reads domain events once" do
    DomainEvent.delete_all
    insert_domain_events(1)

    queries = []
    callback = lambda do |*, payload|
      if payload[:name] == "SCHEMA"
        return
      end

      sql = payload[:sql]
      if sql.start_with?("SELECT")
        queries << sql
      end
    end

    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
      get api_domain_events_path, headers: authorization_header
    end

    assert_response :success
    assert_equal 1, queries.size
    assert_includes queries.first, "domain_events"
  end

  test "the response replaces emails and password digests" do
    password = "real-secret"
    original_email = "hidden.person@example.com"
    user = Users::CreateUser.call(email_address: original_email, password: password)
    renamed_email = "renamed.person@example.com"
    Users::ChangeUserEmail.call(user: user, email_address: renamed_email)

    get api_domain_events_path, headers: authorization_header
    assert_response :success

    assert_not response.body.include?(original_email)
    assert_not response.body.include?(renamed_email)

    created_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    assert_not response.body.include?(created_event.payload["password_digest"])

    body = response.parsed_body
    listed = body["domain_events"].find do |event|
      event["stream_id"] == user.stream_id && event["event_type"] == DomainEvent::EVENT_USER_CREATED
    end
    renamed = body["domain_events"].find do |event|
      event["stream_id"] == user.stream_id && event["event_type"] == DomainEvent::EVENT_USER_EMAIL_CHANGED
    end

    fake_email = "user-#{user.id}@example.com"
    assert_equal fake_email, listed["payload"]["email_address"]
    assert_equal fake_email, renamed["payload"]["email_address"]
    assert_equal %w[created_at event_type id payload stream_id stream_type], listed.keys.sort
    assert_equal user.stream_id, listed["stream_id"]
    assert_equal DomainEvent::STREAM_USER, listed["stream_type"]
    assert listed["created_at"].present?

    candidate = User.new(password_digest: listed["payload"]["password_digest"])
    assert candidate.authenticate(FakeData::GenerateFakeData::PASSWORD)
    assert_equal false, candidate.authenticate(password)
  end

  private
    def authorization_header
      { "Authorization" => "Bearer #{API_TOKEN_FOR_TEST}" }
    end

    def insert_domain_events(count)
      timestamp = Time.current
      rows = Array.new(count) do |index|
        {
          stream_id: SecureRandom.uuid,
          stream_type: DomainEvent::STREAM_ACCOUNT,
          event_type: DomainEvent::EVENT_ACCOUNT_CREATED,
          payload: { "name" => "Account #{index}" },
          sequence: 1,
          created_at: timestamp,
          updated_at: timestamp
        }
      end
      DomainEvent.insert_all!(rows)
    end
  end
end
