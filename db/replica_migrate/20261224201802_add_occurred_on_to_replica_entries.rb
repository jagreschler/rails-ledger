class AddOccurredOnToReplicaEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :entries, :occurred_on, :date
  end
end
