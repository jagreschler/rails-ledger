class AccountsController < ApplicationController
  def index
    @accounts = user_accounts.order(:name)
  end

  def show
    @account = find_account
    @entry_groups = @account.grouped_entries
    @imports = @account.imports_newest_first
    @entry = @account.entries.new
  end

  def new
    @account = user_accounts.new
  end

  def create
    @account = Accounts::CreateAccount.call(user: Current.user, name: account_params[:name])
    redirect_to @account
  rescue ActiveRecord::RecordInvalid => error
    @account = error.record
    render :new, status: :unprocessable_entity
  end

  private
    def user_accounts
      Current.user.open_accounts
    end

    def find_account
      user_accounts.find(params[:id])
    end

    def account_params
      params.expect(account: [ :name ])
    end
end
