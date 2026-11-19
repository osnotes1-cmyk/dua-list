class CreateDuaRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :dua_requests do |t|
      t.references :dua_list, null: false, foreign_key: true
      t.string :submitter_name
      t.string :submitter_email
      t.boolean :anonymous, null: false, default: false
      t.text :body, null: false
      t.integer :status, null: false, default: 0
      t.datetime :completed_at

      t.timestamps
    end
    add_index :dua_requests, [ :dua_list_id, :status ]
  end
end
