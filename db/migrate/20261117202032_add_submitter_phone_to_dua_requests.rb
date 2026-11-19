class AddSubmitterPhoneToDuaRequests < ActiveRecord::Migration[8.0]
  def change
    add_column :dua_requests, :submitter_phone, :string
  end
end
