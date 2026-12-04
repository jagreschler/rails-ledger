# Sign in

A visitor who is not signed in is sent to the sign-in page. A user with the right email and password reaches the home page. Try as guest signs the visitor in as one shared guest and reaches the home page. The guest is the user with email `guest@example.com`. The first use creates that user through `Users::FindOrCreateGuestUser`, which calls `Users::CreateUser` with `GenerateFakeData::PASSWORD`. A second use finds the same user and does not create another. A signed-in user can sign out from the home page and is sent back to the sign-in page.

The sign-in, forgot-password, and reset-password pages use Tailwind. Email and password fields are full width, with a label on each field, and flash messages are readable.

There is no sign-up page and no Google sign-in. To try the app, use Try as guest, or create a personal user in the Rails console with `Users::CreateUser.call(email_address: "you@example.com", password: "...")`, then sign in at `/session/new`. That writes a `user.created` event, and the users table is updated from the event. Do not commit that password. A password reset uses `Users::ChangeUserPassword`.

Main files: `app/controllers/sessions_controller.rb`, `app/commands/users/find_or_create_guest_user.rb`, `app/commands/users/create_user.rb`, `app/controllers/passwords_controller.rb`, `app/controllers/concerns/authentication.rb`, `app/models/user.rb`, `app/models/session.rb`, `app/models/current.rb`, `app/views/sessions/new.html.erb`, `app/views/home/show.html.erb`, `test/integration/sign_in_test.rb`, `test/fixtures/users.yml`.
