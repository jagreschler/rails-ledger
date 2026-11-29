class AccountsController < ApplicationController
  def index
    @accounts = user_accounts.order(:name)
  end

  def show
    @account = find_account
    @entries = @account.entries.order(created_at: :desc)
    @entry = @account.entries.new
  end

  def new
    @account = user_accounts.new
  end

  def create
    @account = user_accounts.new(account_params)

    if @account.save
      redirect_to @account
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def user_accounts
      Current.user.accounts
    end

    def find_account
      user_accounts.find(params[:id])
    end

    def account_params
      params.expect(account: [ :name ])
    end
end
