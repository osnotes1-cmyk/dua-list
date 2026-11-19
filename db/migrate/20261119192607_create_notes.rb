class CreateNotes < ActiveRecord::Migration[8.1]
  def change
    create_table :notes do |t|
      t.references :dua_list, null: false, foreign_key: true
      t.string :author_name
      t.boolean :anonymous, null: false, default: false
      t.text :body, null: false

      t.timestamps
    end
  end
end
