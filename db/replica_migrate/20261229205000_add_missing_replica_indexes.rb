class AddMissingReplicaIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :accounts, :user_id
    add_index :entries, :account_id
    add_index :imports, :account_id
  end
end
