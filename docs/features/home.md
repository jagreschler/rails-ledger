# Home page

The root page is `HomeController#show`. A visitor who is not signed in is sent to the sign-in page. A signed-in user sees one heading, Rails Ledger, a link to their accounts, and a sign-out button. The page sits in the shared centered layout.

Main files: `app/controllers/home_controller.rb`, `app/views/home/show.html.erb`, `config/routes.rb`, `test/integration/home_page_test.rb`.
