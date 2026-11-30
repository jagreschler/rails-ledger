class AddStreamToAccounts < ActiveRecord::Migration[8.1]
  def up
    add_column :accounts, :stream_id, :string
    add_column :accounts, :closed_at, :datetime

    select_values("SELECT id FROM accounts").each do |account_id|
      update("UPDATE accounts SET stream_id = '#{SecureRandom.uuid}' WHERE id = #{account_id.to_i}")
    end

    change_column_null :accounts, :stream_id, false
    add_index :accounts, :stream_id, unique: true
  end

  def down
    remove_index :accounts, :stream_id
    remove_column :accounts, :closed_at
    remove_column :accounts, :stream_id
  end
end
