class Users::ResetGuestFakeData
  class Refused < StandardError; end

  def self.call(user:)
    new(user: user).call
  end

  def initialize(user:)
    @user = user
  end

  def call
    if @user.guest? == false
      raise Refused, "Only the guest can reset fake data."
    end

    User.transaction do
      close_open_accounts
      generate_replacement
    end
  end

  private
    def close_open_accounts
      open_accounts = @user.open_accounts
      open_account_list = open_accounts.to_a
      open_account_list.each do |account|
        Accounts::CloseAccount.call(account: account)
      end
    end

    def generate_replacement
      FakeData::GenerateFakeData.call(
        user_count: 1,
        account_count: FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT,
        email_address: @user.email_address,
        entry_count: FakeData::GenerateFakeData::DEFAULT_ENTRY_COUNT
      )
    end
end
