class DropEventSubscriberPositions < ActiveRecord::Migration[8.1]
  def change
    drop_table :event_subscriber_positions do |t|
      t.string :name, null: false
      t.integer :last_event_id, null: false, default: 0

      t.timestamps
      t.index :name, unique: true
    end
  end
end
