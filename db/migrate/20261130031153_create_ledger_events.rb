class CreateLedgerEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_events do |t|
      t.string :stream_id, null: false
      t.string :stream_type, null: false
      t.string :event_type, null: false
      t.json :payload, null: false
      t.integer :sequence, null: false

      t.timestamps
    end

    add_index :ledger_events, [ :stream_type, :stream_id, :sequence ], unique: true
    add_index :ledger_events, [ :created_at, :id ]
  end
end
