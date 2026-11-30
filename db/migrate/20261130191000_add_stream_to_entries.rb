class AddStreamToEntries < ActiveRecord::Migration[8.1]
  def up
    add_column :entries, :stream_id, :string

    select_values("SELECT id FROM entries").each do |entry_id|
      update("UPDATE entries SET stream_id = '#{SecureRandom.uuid}' WHERE id = #{entry_id.to_i}")
    end

    change_column_null :entries, :stream_id, false
    add_index :entries, :stream_id, unique: true
  end

  def down
    remove_index :entries, :stream_id
    remove_column :entries, :stream_id
  end
end
