class CreateLedgerSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_snapshots do |t|
      t.string :stream_id, null: false
      t.string :stream_type, null: false
      t.integer :balance_cents, null: false
      t.integer :sequence, null: false

      t.timestamps
    end

    add_index :ledger_snapshots, [ :stream_type, :stream_id, :sequence ], unique: true
  end
end
