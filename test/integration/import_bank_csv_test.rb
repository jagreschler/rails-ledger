require "test_helper"

class ImportBankCsvTest < ActionDispatch::IntegrationTest
  test "the account page has the entry fields and a CSV file input" do
    sign_in_as users(:one)
    account = accounts(:checking)

    get account_path(account)

    assert_response :success
    assert_select "input[name=?]", "entry[description]"
    assert_select "input[name=?]", "entry[amount]"
    assert_select "input[type=file][name=?]", "file"
  end

  test "importing the sample file adds five entries and shows them" do
    sign_in_as users(:one)
    account = accounts(:checking)
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(account), params: { file: sample_file }

    assert_redirected_to account_path(account)
    follow_redirect!
    assert_select "td", "Paycheck"
    assert_select "td", "Coffee shop"
    assert_select "td", "Market, downtown"
    assert_equal 5, account.entries.count
    assert_match(/5 entries/, flash[:notice].to_s + response.body)
  end

  test "importing the sample file again adds none" do
    sign_in_as users(:one)
    account = accounts(:checking)
    first_file = fixture_file_upload("bank_export.csv", "text/csv")
    second_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(account), params: { file: first_file }
    post account_import_path(account), params: { file: second_file }

    assert_redirected_to account_path(account)
    follow_redirect!
    assert_equal 5, account.entries.count
    assert_match(/No new entries/, response.body)
  end

  test "bad rows add nothing and list the row numbers" do
    sign_in_as users(:one)
    account = accounts(:checking)
    bad_file = uploaded_csv(<<~CSV)
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00
      not-a-date,Paycheck,10.00
      2026-11-16,,-4.50
    CSV

    post account_import_path(account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, account.entries.count
    assert_select "li", text: /Row 3:/
    assert_select "li", text: /Row 4:/
    assert_nil flash[:alert]
  end

  test "a file with many bad rows still lists the problems" do
    sign_in_as users(:one)
    account = accounts(:checking)
    bad_file = uploaded_csv(many_bad_rows_csv)

    post account_import_path(account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, account.entries.count
    assert_select "li", text: /Row 2:/
    assert_select "li", text: /Row 201:/
    assert_nil flash[:alert]
  end

  test "no file chosen shows a plain message" do
    sign_in_as users(:one)
    account = accounts(:checking)

    post account_import_path(account)

    assert_response :unprocessable_entity
    assert_equal 0, account.entries.count
    assert_select "p, li, div", text: /Choose a CSV file/
  end

  test "a file that is not valid CSV shows a plain message" do
    sign_in_as users(:one)
    account = accounts(:checking)
    bad_file = uploaded_csv("Date,Description,Amount\n\"unclosed")

    post account_import_path(account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, account.entries.count
    assert_select "p, li, div", text: /not valid CSV/
  end

  test "a file that is not valid UTF-8 shows a plain message" do
    sign_in_as users(:one)
    account = accounts(:checking)
    latin1_csv = "Date,Description,Amount\n2026-11-15,Caf\xE9,-4.50\n".b
    bad_file = uploaded_csv(latin1_csv)

    post account_import_path(account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, account.entries.count
    assert_select "p, li, div", text: /not valid UTF-8/
  end

  test "an accented description with a byte order mark imports" do
    sign_in_as users(:one)
    account = accounts(:checking)
    csv_text = "\uFEFFDate,Description,Amount\n2026-11-15,Café,-4.50\n"
    bom_file = uploaded_csv(csv_text)

    post account_import_path(account), params: { file: bom_file }

    assert_redirected_to account_path(account)
    follow_redirect!
    assert_select "td", "Café"
    assert_equal 1, account.entries.count
    assert_match(/1 entry/, response.body)
  end

  test "another user's account is not found" do
    sign_in_as users(:one)
    other_account = accounts(:savings)
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(other_account), params: { file: sample_file }

    assert_response :not_found
    assert_equal 0, other_account.entries.count
  end

  private
    def uploaded_csv(csv_text)
      tempfile = Tempfile.new([ "bank", ".csv" ])
      tempfile.binmode
      tempfile.write(csv_text)
      tempfile.rewind
      Rack::Test::UploadedFile.new(tempfile.path, "text/csv")
    end

    def many_bad_rows_csv
      lines = [ "Date,Description,Amount" ]
      200.times do |index|
        lines << "not-a-date,Row #{index},1.00"
      end
      lines.join("\n")
    end
end
