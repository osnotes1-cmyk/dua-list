class CreateListMemberships < ActiveRecord::Migration[8.0]
  def change
    create_table :list_memberships do |t|
      t.references :dua_list, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    add_index :list_memberships, [ :dua_list_id, :user_id ], unique: true
  end
end
