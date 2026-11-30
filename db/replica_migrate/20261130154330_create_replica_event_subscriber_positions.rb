class CreateReplicaEventSubscriberPositions < ActiveRecord::Migration[8.1]
  def change
    create_table :event_subscriber_positions do |t|
      t.string :name, null: false
      t.integer :last_event_id, null: false, default: 0

      t.timestamps
    end

    add_index :event_subscriber_positions, :name, unique: true
  end
end
