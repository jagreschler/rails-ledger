class DropEventSubscriberPositions < ActiveRecord::Migration[8.1]
  def change
    drop_table :event_subscriber_positions
  end
end
