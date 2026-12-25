class AddImportStreamIdToReplicaEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :entries, :import_stream_id, :string
  end
end
