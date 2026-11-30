class CreateReplicaEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.string :description, null: false
      t.integer :amount_cents, null: false
      t.integer :account_id, null: false
      t.string :stream_id, null: false

      t.timestamps
    end

    add_index :entries, :stream_id, unique: true
  end
end
