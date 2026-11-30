class GenerateFakeData
  PASSWORD = "password"

  Result = Struct.new(:users, :accounts, keyword_init: true)

  def self.call(user_count:, account_count:, environment: Rails.env)
    new(user_count: user_count, account_count: account_count, environment: environment).call
  end

  def initialize(user_count:, account_count:, environment:)
    @user_count = user_count
    @account_count = account_count
    @environment = environment
  end

  def call
    if @environment.production?
      raise "GenerateFakeData refuses to run in production"
    end

    users = []
    accounts = []

    @user_count.times do |user_index|
      email_address = email_address_for(user_index)
      user = Users::CreateUser.call(email_address: email_address, password: PASSWORD)
      users << user
      user_accounts = accounts_for(user)
      accounts.concat(user_accounts)
    end

    Result.new(users: users, accounts: accounts)
  end

  private
    def email_address_for(user_index)
      suffix = SecureRandom.hex(4)
      "fake-user-#{user_index + 1}-#{suffix}@example.com"
    end

    def accounts_for(user)
      created_accounts = []

      @account_count.times do |account_index|
        name = account_name_for(account_index)
        account = Accounts::CreateAccount.call(user: user, name: name)
        created_accounts << account
      end

      created_accounts
    end

    def account_name_for(account_index)
      if account_index < 2
        "Checking"
      else
        "Savings"
      end
    end
end
