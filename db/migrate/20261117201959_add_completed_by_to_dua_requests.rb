class AddCompletedByToDuaRequests < ActiveRecord::Migration[8.0]
  def change
    add_reference :dua_requests, :completed_by, null: true, foreign_key: { to_table: :users }
  end
end
