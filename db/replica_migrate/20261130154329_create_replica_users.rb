class CreateReplicaUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email_address, null: false
      t.string :password_digest, null: false
      t.string :stream_id, null: false

      t.timestamps
    end

    add_index :users, :email_address, unique: true
    add_index :users, :stream_id, unique: true
  end
end
