class RecordUserStreams < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :stream_id, :string, null: false
    add_index :users, :stream_id, unique: true
  end
end
