require "test_helper"

class AccountCommandsTest < ActiveSupport::TestCase
  test "creating an account publishes account.created and builds the account" do
    account = Accounts::CreateAccount.call(user: users(:one), name: "Emergency fund")

    assert_equal "Emergency fund", account.name
    assert_equal users(:one), account.user
    domain_event = DomainEvent.find_by!(stream_id: account.stream_id, event_type: DomainEvent::EVENT_ACCOUNT_CREATED)
    assert_equal account.id, domain_event.payload["id"]
    assert_equal "Emergency fund", domain_event.payload["name"]
  end

  test "two new accounts get different ids that match their created events" do
    first_account = Accounts::CreateAccount.call(user: users(:one), name: "First checking")
    second_account = Accounts::CreateAccount.call(user: users(:one), name: "Second checking")

    assert_not_equal first_account.id, second_account.id
    first_event = DomainEvent.find_by!(stream_id: first_account.stream_id, event_type: DomainEvent::EVENT_ACCOUNT_CREATED)
    second_event = DomainEvent.find_by!(stream_id: second_account.stream_id, event_type: DomainEvent::EVENT_ACCOUNT_CREATED)
    assert_equal first_account.id, first_event.payload["id"]
    assert_equal second_account.id, second_event.payload["id"]
  end

  test "a blank account name is rejected before any event" do
    assert_no_difference -> { DomainEvent.count } do
      assert_no_difference -> { Account.count } do
        assert_raises(ActiveRecord::RecordInvalid) do
          Accounts::CreateAccount.call(user: users(:one), name: "")
        end
      end
    end
  end

  test "renaming an account publishes account.renamed" do
    account = Accounts::CreateAccount.call(user: users(:one), name: "Emergency fund")

    renamed_account = Accounts::RenameAccount.call(account: account, name: "Rainy day")

    assert_equal "Rainy day", renamed_account.name
    domain_event = DomainEvent.find_by!(stream_id: account.stream_id, event_type: DomainEvent::EVENT_ACCOUNT_RENAMED)
    assert_equal "Rainy day", domain_event.payload["name"]
  end

  test "closing an account publishes account.closed" do
    account = Accounts::CreateAccount.call(user: users(:one), name: "Emergency fund")

    closed_account = Accounts::CloseAccount.call(account: account)

    assert closed_account.closed_at.present?
    domain_event = DomainEvent.find_by!(stream_id: account.stream_id, event_type: DomainEvent::EVENT_ACCOUNT_CLOSED)
    assert domain_event.payload["closed_at"].present?
  end
end
