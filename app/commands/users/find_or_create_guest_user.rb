class Users::FindOrCreateGuestUser
  EMAIL_ADDRESS = "guest@example.com"

  def self.call
    new.call
  end

  def call
    guest_user = User.find_by(email_address: EMAIL_ADDRESS)
    if guest_user.present?
      return guest_user
    end

    Users::CreateUser.call(email_address: EMAIL_ADDRESS, password: FakeData::GenerateFakeData::PASSWORD)
  end
end
