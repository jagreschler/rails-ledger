require "test_helper"

class ImportHistoryTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @account = accounts(:checking)
  end

  test "after an upload the account page lists the file name and entries added" do
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(@account), params: { file: sample_file }
    follow_redirect!

    assert_select "h2", "Import history"
    assert_select "td", "bank_export.csv"
    assert_select "td", "5"
  end

  test "two imports show newest first and a zero count" do
    first_file = fixture_file_upload("bank_export.csv", "text/csv")
    second_file = fixture_file_upload("bank_export.csv", "text/csv")
    first_imported_at = Time.zone.parse("2026-12-24 15:04:05")
    second_imported_at = Time.zone.parse("2026-12-24 16:07:08")

    travel_to first_imported_at do
      post account_import_path(@account), params: { file: first_file }
    end
    travel_to second_imported_at do
      post account_import_path(@account), params: { file: second_file }
    end
    get account_path(@account)

    history_rows = css_select("#import-history tbody tr")
    newest_row = history_rows.first
    older_row = history_rows.last
    newest_cells = newest_row.css("td")
    older_cells = older_row.css("td")
    newest_count = newest_cells.last.text
    older_count = older_cells.last.text
    assert_equal "0", newest_count
    assert_equal "5", older_count
  end

  test "an account with no imports says there are none yet" do
    get account_path(@account)

    assert_select "p", "No imports yet."
  end

  test "a refused upload and an invalid entry still show the earlier import" do
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")
    post account_import_path(@account), params: { file: sample_file }
    bad_file = uploaded_csv(<<~CSV)
      Date,Description,Amount
      not-a-date,Paycheck,10.00
    CSV

    post account_import_path(@account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_select "td", "bank_export.csv"
    assert_select "td", "5"

    post account_entries_path(@account), params: { entry: { description: "", amount: "1.00" } }

    assert_response :unprocessable_entity
    assert_select "td", "bank_export.csv"
    assert_select "td", "5"
  end

  test "another account's imports are not listed" do
    other_account = Accounts::CreateAccount.call(user: users(:one), name: "Other checking")
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")
    post account_import_path(@account), params: { file: sample_file }

    get account_path(other_account)

    assert_response :success
    assert_select "p", "No imports yet."
    assert_select "td", text: "bank_export.csv", count: 0
  end

  private
    def uploaded_csv(csv_text)
      tempfile = Tempfile.new([ "bank", ".csv" ])
      tempfile.binmode
      tempfile.write(csv_text)
      tempfile.rewind
      Rack::Test::UploadedFile.new(tempfile.path, "text/csv")
    end
end
