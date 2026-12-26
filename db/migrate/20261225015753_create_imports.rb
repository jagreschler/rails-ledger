class CreateImports < ActiveRecord::Migration[8.1]
  def change
    create_table :imports do |t|
      t.references :account, null: false, foreign_key: true
      t.string :stream_id, null: false
      t.string :filename, null: false
      t.integer :created_entries_count, null: false
      t.datetime :imported_at, null: false

      t.timestamps
    end
    add_index :imports, :stream_id, unique: true
  end
end
