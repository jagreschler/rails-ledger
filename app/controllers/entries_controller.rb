class EntriesController < ApplicationController
  def create
    @account = find_account
    @entry = @account.entries.new(entry_params)

    if @entry.save
      @entries = @account.entries.order(created_at: :desc)
      @entry = @account.entries.new

      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to @account }
      end
    else
      @entries = @account.entries.order(created_at: :desc)
      render "accounts/show", status: :unprocessable_entity
    end
  end

  private
    def find_account
      accounts = Current.user.accounts
      accounts.find(params[:account_id])
    end

    def entry_params
      params.expect(entry: [ :description, :amount ])
    end
end
