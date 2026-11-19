class CreateDuaLists < ActiveRecord::Migration[8.0]
  def change
    create_table :dua_lists do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.string :trip_type, null: false, default: "umrah"
      t.date :trip_date
      t.datetime :closes_at
      t.string :slug, null: false
      t.integer :max_per_person, default: 3
      t.text :message

      t.timestamps
    end
    add_index :dua_lists, :slug, unique: true
  end
end
