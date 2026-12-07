namespace :fake_data do
  desc "Create fake users, accounts, and entries through domain commands. Optional USERS, ACCOUNTS, EMAIL, and ENTRIES. Refuses production."
  task generate: :environment do
    default_user_count = FakeData::GenerateFakeData::DEFAULT_USER_COUNT.to_s
    default_account_count = FakeData::GenerateFakeData::DEFAULT_ACCOUNT_COUNT.to_s
    default_entry_count = FakeData::GenerateFakeData::DEFAULT_ENTRY_COUNT.to_s
    user_count = ENV.fetch("USERS", default_user_count).to_i
    account_count = ENV.fetch("ACCOUNTS", default_account_count).to_i
    entry_count = ENV.fetch("ENTRIES", default_entry_count).to_i
    email_address = ENV["EMAIL"]
    result = FakeData::GenerateFakeData.call(
      user_count: user_count,
      account_count: account_count,
      email_address: email_address,
      entry_count: entry_count
    )
    users = result.users
    accounts = result.accounts
    entries = result.entries
    puts "Created #{users.size} users, #{accounts.size} accounts, and #{entries.size} entries."
    puts "Password: #{FakeData::GenerateFakeData::PASSWORD}"
    users.each do |user|
      puts user.email_address
    end
  end
end
