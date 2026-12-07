class MakeDomainEventUserOptional < ActiveRecord::Migration[8.1]
  def change
    change_column_null :domain_events, :user_id, true
  end
end
