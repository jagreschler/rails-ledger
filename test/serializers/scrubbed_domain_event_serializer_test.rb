require "test_helper"

class ScrubbedDomainEventSerializerTest < ActiveSupport::TestCase
  test "one user keeps the same fake email on later events" do
    user = Users::CreateUser.call(email_address: "first.real@example.com", password: "real-secret")
    Users::ChangeUserEmail.call(user: user, email_address: "second.real@example.com")
    Users::ChangeUserPassword.call(user: user, password: "another-secret")

    created_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    email_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_EMAIL_CHANGED)
    password_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_PASSWORD_CHANGED)

    created_serializer = ScrubbedDomainEventSerializer.new(created_event)
    email_serializer = ScrubbedDomainEventSerializer.new(email_event)
    password_serializer = ScrubbedDomainEventSerializer.new(password_event)
    created_payload = created_serializer.scrub_payload
    email_payload = email_serializer.scrub_payload
    password_payload = password_serializer.scrub_payload

    fake_email = "user-#{user.id}@example.com"
    assert_equal fake_email, created_payload["email_address"]
    assert_equal fake_email, email_payload["email_address"]
    assert_not created_payload["email_address"].include?("first.real@example.com")
    assert_not email_payload["email_address"].include?("second.real@example.com")
    assert_equal created_payload["password_digest"], password_payload["password_digest"]
    assert_not_equal created_event.payload["password_digest"], created_payload["password_digest"]
  end

  test "two scrubs share one fixed digest that signs in with the fake password" do
    user = Users::CreateUser.call(email_address: "stable.person@example.com", password: "real-secret")
    created_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    first_serializer = ScrubbedDomainEventSerializer.new(created_event)
    second_serializer = ScrubbedDomainEventSerializer.new(created_event)
    first_scrub = first_serializer.scrub_payload
    second_scrub = second_serializer.scrub_payload

    assert_equal first_scrub["password_digest"], second_scrub["password_digest"]
    assert_equal "$2a$12$ZvBc5TSj4Ct3x6PrPTwjB.xeM5vfYbQ7Tuvs3c/AlZTGEFKhwKgTC", first_scrub["password_digest"]

    candidate = User.new(password_digest: first_scrub["password_digest"])
    assert candidate.authenticate(FakeData::GenerateFakeData::PASSWORD)
  end

  test "the scrubbed digest signs in with the fake-data password" do
    password = "real-secret"
    user = Users::CreateUser.call(email_address: "secret.person@example.com", password: password)
    created_event = DomainEvent.find_by!(stream_id: user.stream_id, event_type: DomainEvent::EVENT_USER_CREATED)
    serializer = ScrubbedDomainEventSerializer.new(created_event)
    payload = serializer.scrub_payload

    candidate = User.new(password_digest: payload["password_digest"])
    assert candidate.authenticate(FakeData::GenerateFakeData::PASSWORD)
    assert_equal false, candidate.authenticate(password)
  end

  test "a bank CSV filename is replaced with a fixed fake" do
    account = accounts(:checking)
    fixture_file = file_fixture("bank_export.csv")
    csv_text = fixture_file.read
    Entries::ImportBankCsv.call(account: account, csv: csv_text, filename: "checking-1234.csv")
    import = Import.find_by!(account_id: account.id)
    imported_event = DomainEvent.find_by!(stream_id: import.stream_id)
    serializer = ScrubbedDomainEventSerializer.new(imported_event)
    payload = serializer.scrub_payload

    assert_equal ScrubbedDomainEventSerializer::FAKE_FILENAME, payload["filename"]
    assert_equal "checking-1234.csv", imported_event.payload["filename"]
  end
end
