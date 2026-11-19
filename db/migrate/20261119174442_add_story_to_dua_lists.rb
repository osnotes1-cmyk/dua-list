class AddStoryToDuaLists < ActiveRecord::Migration[8.1]
  def change
    add_column :dua_lists, :story, :text
  end
end
