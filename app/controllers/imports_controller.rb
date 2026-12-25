class ImportsController < ApplicationController
  def create
    @account = find_account
    uploaded_file = params[:file]
    if uploaded_file.blank?
      render_import_problems("Choose a CSV file.")
      return
    end

    csv_text = read_csv(uploaded_file)
    created_entries = Entries::ImportBankCsv.call(account: @account, csv: csv_text)
    created_count = created_entries.size
    view_helpers = helpers
    notice = view_helpers.import_notice(created_count)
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
      File.read(path, encoding: "bom|utf-8")
    end

    def render_import_problems(message)
      @entry_groups = @account.grouped_entries
      @entry = @account.entries.new
      @import_problems = message.split("\n")
      render "accounts/show", status: :unprocessable_entity
    end
end
