require "test_helper"

class GenerateFakeDataTest < ActiveSupport::TestCase
  test "it creates users and same-name accounts through the existing commands" do
    user_count = User.count
    account_count = Account.count
    entry_count = Entry.count
    user_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    account_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ACCOUNT_CREATED).count
    entry_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count

    result = FakeData::GenerateFakeData.call(user_count: 1, account_count: 2)
    expected_entry_count = 2 * FakeData::GenerateFakeData::DEFAULT_ENTRY_COUNT

    assert_equal user_count + 1, User.count
    assert_equal account_count + 2, Account.count
    assert_equal entry_count + expected_entry_count, Entry.count
    assert_equal user_event_count + 1, DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    assert_equal account_event_count + 2, DomainEvent.where(event_type: DomainEvent::EVENT_ACCOUNT_CREATED).count
    assert_equal entry_event_count + expected_entry_count, DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count

    users = result.users
    assert_equal 1, users.size
    user = users.first
    accounts = result.accounts
    first_account = accounts.first
    second_account = accounts.last
    assert_equal "Checking", first_account.name
    assert_equal "Checking", second_account.name
    assert_not_equal first_account.id, second_account.id

    signed_in_user = User.authenticate_by(email_address: user.email_address, password: FakeData::GenerateFakeData::PASSWORD)
    assert_equal user, signed_in_user
  end

  test "a default run records at least 50 entries and each balance matches its entries" do
    entry_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count

    result = FakeData::GenerateFakeData.call(
      user_count: FakeData::GenerateFakeData::DEFAULT_USER_COUNT,
      account_count: FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT
    )

    entries = result.entries
    assert_operator entries.size, :>=, 50
    recorded_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_ENTRY_CREATED).count
    assert_equal entry_event_count + entries.size, recorded_event_count

    entry_ids = entries.map { |entry| entry.id }
    stored_entries = Entry.where(id: entry_ids)
    stored_entries.each do |stored_entry|
      assert_nil stored_entry.reversal_of_stream_id
      assert_nil stored_entry.reversal_initiated_at
    end

    accounts = result.accounts
    assert_operator accounts.size, :>, 1
    accounts.each do |account|
      account_entries = Entry.where(account_id: account.id)
      entry_count = account_entries.count
      assert_operator entry_count, :>, 0
      summed_cents = account_entries.sum(:amount_cents)
      balance_cents = account.balance_cents
      assert_equal summed_cents, balance_cents
    end
  end

  test "it adds accounts and entries to an existing user and creates no users" do
    user = users(:one)
    user_count = User.count
    user_event_count = DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    account_count = Account.where(user_id: user.id).count
    entry_count = Entry.count
    added_account_count = 2
    expected_entry_count = added_account_count * FakeData::GenerateFakeData::DEFAULT_ENTRY_COUNT

    result = FakeData::GenerateFakeData.call(
      user_count: 3,
      account_count: added_account_count,
      email_address: user.email_address
    )

    assert_equal user_count, User.count
    assert_equal user_event_count, DomainEvent.where(event_type: DomainEvent::EVENT_USER_CREATED).count
    stored_account_count = Account.where(user_id: user.id).count
    assert_equal account_count + added_account_count, stored_account_count
    assert_equal entry_count + expected_entry_count, Entry.count

    users = result.users
    assert_equal 1, users.size
    assert_equal user, users.first
    accounts = result.accounts
    assert_equal added_account_count, accounts.size
    account_ids = []
    accounts.each do |account|
      assert_equal user.id, account.user_id
      account_ids << account.id
    end
    entries = result.entries
    assert_equal expected_entry_count, entries.size
    entries.each do |entry|
      assert_includes account_ids, entry.account_id
    end
  end

  test "an entry count of 50 gives each account 50 entries" do
    entry_count = 50
    account_count = 2

    result = FakeData::GenerateFakeData.call(
      user_count: 1,
      account_count: account_count,
      entry_count: entry_count
    )

    accounts = result.accounts
    assert_equal account_count, accounts.size
    accounts.each do |account|
      account_entries = Entry.where(account_id: account.id)
      assert_equal entry_count, account_entries.count
    end
    entries = result.entries
    assert_equal account_count * entry_count, entries.size
  end

  test "it raises when no user has that email address" do
    user_count = User.count
    account_count = Account.count
    entry_count = Entry.count
    email_address = "missing@example.com"

    error = assert_raises(RuntimeError) do
      FakeData::GenerateFakeData.call(user_count: 1, account_count: 2, email_address: email_address)
    end
    assert_equal "FakeData::GenerateFakeData could not find a user with email address #{email_address}", error.message

    assert_equal user_count, User.count
    assert_equal account_count, Account.count
    assert_equal entry_count, Entry.count
  end

  test "it refuses to run in production" do
    user_count = User.count
    account_count = Account.count
    event_count = DomainEvent.count

    production = ActiveSupport::EnvironmentInquirer.new("production")
    error = assert_raises(RuntimeError) do
      FakeData::GenerateFakeData.call(user_count: 1, account_count: 2, environment: production)
    end
    assert_equal "FakeData::GenerateFakeData refuses to run in production", error.message

    assert_equal user_count, User.count
    assert_equal account_count, Account.count
    assert_equal event_count, DomainEvent.count
  end
end
