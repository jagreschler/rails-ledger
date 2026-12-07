require "test_helper"

class ResetFakeDataTest < ActionDispatch::IntegrationTest
  test "the guest can reset the ledger back to a fresh fake set" do
    post guest_session_path
    follow_redirect!

    get root_path
    assert_select "button", "Reset fake data"

    post accounts_path, params: { account: { name: "Old checking" } }
    follow_redirect!

    post guest_fake_data_path

    assert_redirected_to accounts_path
    follow_redirect!
    assert_response :success
    assert_select "a", text: /\AChecking \(\d+\)\z/, count: FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT
    assert_select "a", text: /Old checking/, count: 0

    session_record = Session.last
    guest_user = session_record.user
    accounts = guest_user.accounts
    old_account = accounts.find_by(name: "Old checking")
    assert old_account.closed_at.present?

    open_accounts = guest_user.open_accounts
    fresh_account = open_accounts.first
    get account_path(fresh_account)
    assert_select ".entry-line", count: FakeData::GenerateFakeData::DEFAULT_ENTRY_COUNT
    assert_select ".entry-description", text: "Paycheck"

    post guest_fake_data_path
    follow_redirect!
    assert_select "a", text: /\AChecking \(\d+\)\z/, count: FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT

    guest_user.reload
    open_accounts = guest_user.open_accounts
    open_account_count = open_accounts.count
    assert_equal FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT, open_account_count
    old_account.reload
    assert old_account.closed_at.present?

    closed_events = DomainEvent.where(
      user_id: guest_user.id,
      event_type: DomainEvent::EVENT_ACCOUNT_CLOSED
    )
    assert_operator closed_events.count, :>=, 1
  end

  test "another user does not see reset fake data and a post is refused" do
    sign_in_as users(:one)
    owned_accounts = users(:one).accounts
    account_count = owned_accounts.count

    get root_path
    assert_select "button", text: "Reset fake data", count: 0

    assert_no_difference -> { Account.count } do
      post guest_fake_data_path
    end

    assert_redirected_to root_path
    follow_redirect!
    assert_select "div", text: /Only the guest can reset fake data/
    owned_accounts = users(:one).accounts
    assert_equal account_count, owned_accounts.count
    first_account = owned_accounts.first
    assert_nil first_account.closed_at
  end
end
