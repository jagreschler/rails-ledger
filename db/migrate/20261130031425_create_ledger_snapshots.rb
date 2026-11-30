class CreateLedgerSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_snapshots do |t|
      t.references :user, null: false, foreign_key: true
      t.string :stream_id, null: false
      t.string :stream_type, null: false
      t.integer :balance_cents, null: false
      t.integer :sequence, null: false

      t.timestamps
    end

    add_index :ledger_snapshots, [ :user_id, :stream_type, :stream_id, :sequence ],
      unique: true,
      name: "index_ledger_snapshots_on_user_and_stream_sequence"
  end
end
