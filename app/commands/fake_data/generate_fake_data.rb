class FakeData::GenerateFakeData
  PASSWORD = "password"
  DEFAULT_USER_COUNT = 3
  DEFAULT_ACCOUNT_COUNT = 2
  DEFAULT_ENTRY_COUNT = 9

  SAMPLE_TRANSACTIONS = [
    { description: "Paycheck", amount: "2450.00" },
    { description: "Groceries", amount: "-86.42" },
    { description: "Rent", amount: "-1500.00" },
    { description: "Coffee", amount: "-4.75" },
    { description: "Freelance payment", amount: "650.00" },
    { description: "Electric bill", amount: "-92.18" }
  ].freeze

  Result = Struct.new(:users, :accounts, :entries, keyword_init: true)

  def self.call(user_count:, account_count:, environment: Rails.env, email_address: nil, entry_count: DEFAULT_ENTRY_COUNT)
    new(
      user_count: user_count,
      account_count: account_count,
      environment: environment,
      email_address: email_address,
      entry_count: entry_count
    ).call
  end

  def initialize(user_count:, account_count:, environment:, email_address: nil, entry_count: DEFAULT_ENTRY_COUNT)
    @user_count = user_count
    @account_count = account_count
    @environment = environment
    @email_address = email_address
    @entry_count = entry_count
  end

  def call
    if @environment.production?
      raise "FakeData::GenerateFakeData refuses to run in production"
    end

    users = collect_users
    accounts = []
    entries = []

    users.each do |user|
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
    def collect_users
      if @email_address.present?
        user = find_user
        return [ user ]
      end

      created_users = []

      @user_count.times do |user_index|
        email_address = email_address_for(user_index)
        user = Users::CreateUser.call(email_address: email_address, password: PASSWORD)
        created_users << user
      end

      created_users
    end

    def find_user
      user = User.find_by(email_address: @email_address)
      if user.nil?
        raise "FakeData::GenerateFakeData could not find a user with email address #{@email_address}"
      end

      user
    end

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
      sample_count = SAMPLE_TRANSACTIONS.size

      @entry_count.times do |entry_index|
        sample_index = entry_index % sample_count
        sample_entry = SAMPLE_TRANSACTIONS[sample_index]
        description = sample_entry[:description]
        amount = sample_entry[:amount]
        entry = Entries::CreateEntry.call(
          account: account,
          description: description,
          amount: amount
        )
        created_entries << entry
      end

      created_entries
    end

    def account_name_for(account_index)
      if account_index < 2
        "Checking"
      else
        "Savings"
      end
    end
end
