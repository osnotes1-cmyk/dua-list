class AddFindableToDuaLists < ActiveRecord::Migration[8.1]
  def change
    add_column :dua_lists, :findable, :boolean, null: false, default: true
  end
end
