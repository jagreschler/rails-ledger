class CreateReplicaAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.integer :user_id, null: false
      t.string :stream_id, null: false
      t.datetime :closed_at

      t.timestamps
    end

    add_index :accounts, :stream_id, unique: true
  end
end
