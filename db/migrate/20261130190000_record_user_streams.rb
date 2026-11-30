class RecordUserStreams < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :stream_id, :string
    execute "UPDATE users SET stream_id = CAST(id AS TEXT)"
    change_column_null :users, :stream_id, false
    add_index :users, :stream_id, unique: true
    change_column_null :domain_events, :user_id, true
    add_index :domain_events, [ :stream_type, :stream_id, :sequence ],
      unique: true,
      where: "stream_type = 'user'",
      name: "index_domain_events_on_user_stream_sequence"
  end

  def down
    remove_index :domain_events, name: "index_domain_events_on_user_stream_sequence"
    change_column_null :domain_events, :user_id, false
    remove_index :users, :stream_id
    remove_column :users, :stream_id
  end
end
