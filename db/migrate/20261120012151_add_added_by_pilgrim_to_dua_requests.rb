class AddAddedByPilgrimToDuaRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :dua_requests, :added_by_pilgrim, :boolean, null: false, default: false
  end
end
