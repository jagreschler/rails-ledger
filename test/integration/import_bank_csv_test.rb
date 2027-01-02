require "test_helper"

class ImportBankCsvTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @account = accounts(:checking)
  end

  test "the account page has the entry fields and a CSV file input" do
    get account_path(@account)

    assert_response :success
    assert_select "input[name=?]", "entry[description]"
    assert_select "input[name=?]", "entry[amount]"
    assert_select "input[type=file][name=?]", "file"
  end

  test "importing the sample file adds five entries and shows them" do
    sample_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(@account), params: { file: sample_file }

    assert_redirected_to account_path(@account)
    follow_redirect!
    assert_select "td", "Paycheck"
    assert_select "td", "Coffee shop"
    assert_select "td", "Market, downtown"
    assert_equal 5, @account.entries.count
    assert_select "div", "5 entries were added."
  end

  test "importing the sample file again adds none" do
    first_file = fixture_file_upload("bank_export.csv", "text/csv")
    second_file = fixture_file_upload("bank_export.csv", "text/csv")

    post account_import_path(@account), params: { file: first_file }
    post account_import_path(@account), params: { file: second_file }

    assert_redirected_to account_path(@account)
    follow_redirect!
    assert_equal 5, @account.entries.count
    assert_select "div", "No new entries."
  end

  test "bad rows add nothing and list the row numbers" do
    bad_file = uploaded_csv(<<~CSV)
      Date,Description,Amount
      2026-11-15,Paycheck,1250.00
      not-a-date,Paycheck,10.00
      2026-11-16,,-4.50
    CSV

    post account_import_path(@account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, @account.entries.count
    assert_select "li", text: /Row 3:/
    assert_select "li", text: /Row 4:/
  end

  test "a file with many bad rows still lists the problems" do
    bad_file = uploaded_csv(many_bad_rows_csv)

    post account_import_path(@account), params: { file: bad_file }

    assert_response :unprocessable_entity
    assert_equal 0, @account.entries.count
    assert_select "li", text: /Row 2:/
    assert_select "li", text: /Row 401:/
  end

  test "a file without the bank CSV header shows a plain message" do
    headerless_file = uploaded_csv("2026-11-15,Paycheck,1250.00\n")

    post account_import_path(@account), params: { file: headerless_file }

    assert_response :unprocessable_entity
    assert_equal 0, @account.entries.count
    assert_select "li", "The file must start with the header Date,Description,Amount."
  end

  test "a missing or unreadable file shows a plain message" do
    post account_import_path(@account)
    assert_response :unprocessable_entity
    assert_select "li", "Choose a CSV file."

    malformed_file = uploaded_csv("Date,Description,Amount\n\"unclosed")
    post account_import_path(@account), params: { file: malformed_file }
    assert_response :unprocessable_entity
    assert_select "li", "The file is not a valid UTF-8 CSV."

    latin1_csv = "Date,Description,Amount\n2026-11-15,Caf\xE9,-4.50\n".b
    latin1_file = uploaded_csv(latin1_csv)
    post account_import_path(@account), params: { file: latin1_file }
    assert_response :unprocessable_entity
    assert_equal 0, @account.entries.count
    assert_select "li", "The file is not a valid UTF-8 CSV."
  end

  test "a UTF-16 file with a byte order mark is refused" do
    utf16_csv = "\xFF\xFE".b + "Date,Description,Amount\n2026-11-15,Coffee,-4.50\n".encode("UTF-16LE").b
    utf16_file = uploaded_csv(utf16_csv)

    post account_import_path(@account), params: { file: utf16_file }

    assert_response :unprocessable_entity
    assert_equal 0, @account.entries.count
    assert_select "li", "The file is not a valid UTF-8 CSV."
  end

  test "an accented description with a byte order mark imports" do
    csv_text = "\uFEFFDate,Description,Amount\n2026-11-15,Café,-4.50\n"
    bom_file = uploaded_csv(csv_text)

    post account_import_path(@account), params: { file: bom_file }

    assert_redirected_to account_path(@account)
    follow_redirect!
    assert_select "td", "Café"
    assert_equal 1, @account.entries.count
    assert_select "div", "1 entry was added."
  end

  test "another user's account is not found" do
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
      400.times do |index|
        lines << "not-a-date,Row #{index},1.00"
      end
      lines.join("\n")
    end
end
