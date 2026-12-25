class EntriesController < ApplicationController
  def create
    @account = find_account
    submitted_entry = entry_params
    Entries::CreateEntry.call(
      account: @account,
      description: submitted_entry[:description],
      amount: submitted_entry[:amount]
    )
    @entry_groups = @account.grouped_entries
    @entry = @account.entries.new

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to @account }
    end
  rescue ActiveRecord::RecordInvalid => error
    @entry = error.record
    @entry_groups = @account.grouped_entries
    @imports = @account.imports_newest_first
    render "accounts/show", status: :unprocessable_entity
  end

  def reverse
    account = find_account
    entry = account.entries.find(params[:id])
    Entries::ReverseEntry.call(entry: entry, user: Current.user)
    redirect_to account
  rescue Entries::ReverseEntry::Refused => refusal
    redirect_to account, alert: refusal.message
  end

  private
    def find_account
      accounts = Current.user.open_accounts
      accounts.find(params[:account_id])
    end

    def entry_params
      params.expect(entry: [ :description, :amount ])
    end
end
