require "test_helper"

class GenerateFakeDataTest < ActiveSupport::TestCase
  test "it creates users and same-name accounts through the existing commands" do
    user_count = User.count
    account_count = Account.count
    entry_count = Entry.count
    user_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    account_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ACCOUNT_CREATED).count
    entry_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count

    result = GenerateFakeData.call(user_count: 1, account_count: 2)

    assert_equal user_count + 1, User.count
    assert_equal account_count + 2, Account.count
    assert_equal entry_count + 4, Entry.count
    assert_equal user_event_count + 1, DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    assert_equal account_event_count + 2, DomainEvent.where(event_type: DomainEvent::EVENT_ACCOUNT_CREATED).count
    assert_equal entry_event_count + 4, DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count

    users = result.users
    assert_equal 1, users.size
    user = users.first
    accounts = result.accounts
    first_account = accounts.first
    second_account = accounts.last
    assert_equal "Checking", first_account.name
    assert_equal "Checking", second_account.name
    assert_not_equal first_account.id, second_account.id

    signed_in_user = User.authenticate_by(email_address: user.email_address, password: GenerateFakeData::PASSWORD)
    assert_equal user, signed_in_user
  end

  test "it refuses to run in production" do
    user_count = User.count
    account_count = Account.count
    event_count = DomainEvent.count

    production = ActiveSupport::EnvironmentInquirer.new("production")
    error = assert_raises(RuntimeError) do
      GenerateFakeData.call(user_count: 1, account_count: 2, environment: production)
    end
    assert_equal "GenerateFakeData refuses to run in production", error.message

    assert_equal user_count, User.count
    assert_equal account_count, Account.count
    assert_equal event_count, DomainEvent.count
  end
end
