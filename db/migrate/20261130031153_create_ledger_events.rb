class CreateLedgerEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_events do |t|
      t.references :user, null: false, foreign_key: true
      t.string :stream_id, null: false
      t.string :stream_type, null: false
      t.string :event_type, null: false
      t.json :payload, null: false
      t.integer :sequence, null: false

      t.timestamps
    end

    add_index :ledger_events, [ :user_id, :stream_type, :stream_id, :sequence ],
      unique: true,
      name: "index_ledger_events_on_user_and_stream_sequence"
    add_index :ledger_events, [ :created_at, :id ]
  end
end
