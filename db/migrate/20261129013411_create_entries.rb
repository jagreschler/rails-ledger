class CreateEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.string :description, null: false
      t.integer :amount_cents, null: false
      t.references :account, null: false, foreign_key: true

      t.timestamps
    end
  end
end
