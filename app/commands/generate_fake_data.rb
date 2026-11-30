class GenerateFakeData
  PASSWORD = "password"

  Result = Struct.new(:users, :accounts, :entries, keyword_init: true)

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
    entries = []

    @user_count.times do |user_index|
      email_address = email_address_for(user_index)
      user = Users::CreateUser.call(email_address: email_address, password: PASSWORD)
      users << user
      user_accounts = accounts_for(user)
      accounts.concat(user_accounts)
      user_accounts.each do |account|
        account_entries = entries_for(account)
        entries.concat(account_entries)
      end
    end

    Result.new(users: users, accounts: accounts, entries: entries)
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

    def entries_for(account)
      created_entries = []
      sample_entries.each do |sample_entry|
        entry = Entries::CreateEntry.call(
          account: account,
          description: sample_entry[:description],
          amount: sample_entry[:amount]
        )
        created_entries << entry
      end
      created_entries
    end

    def sample_entries
      [
        { description: "Paycheck", amount: "10.00" },
        { description: "Groceries", amount: "-4.25" }
      ]
    end

    def account_name_for(account_index)
      if account_index < 2
        "Checking"
      else
        "Savings"
      end
    end
end
