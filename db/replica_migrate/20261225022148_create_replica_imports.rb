class CreateReplicaImports < ActiveRecord::Migration[8.1]
  def change
    create_table :imports do |t|
      t.integer :account_id, null: false
      t.string :stream_id, null: false
      t.string :filename, null: false
      t.integer :created_entries_count, null: false
      t.datetime :imported_at, null: false

      t.timestamps
    end

    add_index :imports, :stream_id, unique: true
  end
end
