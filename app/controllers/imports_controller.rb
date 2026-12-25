class ImportsController < ApplicationController
  def create
    @account = find_account
    uploaded_file = params[:file]
    if uploaded_file.blank?
      render_import_problems("Choose a CSV file.")
      return
    end

    csv_text = read_csv(uploaded_file)
    if csv_text.nil?
      render_import_problems("The file is not valid UTF-8.")
      return
    end

    created_entries = Entries::ImportBankCsv.call(account: @account, csv: csv_text)
    notice = import_notice(created_entries.size)
    redirect_to @account, notice: notice
  rescue Entries::ImportBankCsv::Refused => refusal
    render_import_problems(refusal.message)
  end

  private
    def find_account
      accounts = Current.user.open_accounts
      accounts.find(params[:account_id])
    end

    def read_csv(uploaded_file)
      path = uploaded_file.path
      csv_text = File.read(path, encoding: "bom|utf-8")
      if csv_text.valid_encoding? == false
        return nil
      end

      csv_text
    rescue Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError
      nil
    end

    def import_notice(created_count)
      if created_count == 0
        "No new entries."
      elsif created_count == 1
        "1 entry was added."
      else
        "#{created_count} entries were added."
      end
    end

    def render_import_problems(message)
      @entry_groups = @account.grouped_entries
      @entry = @account.entries.new
      @import_problems = message.split("\n")
      render "accounts/show", status: :unprocessable_entity
    end
end
