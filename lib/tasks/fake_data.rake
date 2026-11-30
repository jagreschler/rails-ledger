namespace :fake_data do
  desc "Create fake users and accounts through domain commands. Optional USERS and ACCOUNTS. Refuses production."
  task generate: :environment do
    user_count = ENV.fetch("USERS", "3").to_i
    account_count = ENV.fetch("ACCOUNTS", "2").to_i
    result = GenerateFakeData.call(user_count: user_count, account_count: account_count)
    users = result.users
    accounts = result.accounts
    entries = result.entries
    puts "Created #{users.size} users, #{accounts.size} accounts, and #{entries.size} entries."
    puts "Password: #{GenerateFakeData::PASSWORD}"
    users.each do |user|
      puts user.email_address
    end
  end
end
