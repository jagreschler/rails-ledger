class AddReversalColumnsToReplicaEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :entries, :reversal_of_stream_id, :string
    add_index :entries, :reversal_of_stream_id
    add_column :entries, :reversal_initiated_at, :datetime
  end
end
