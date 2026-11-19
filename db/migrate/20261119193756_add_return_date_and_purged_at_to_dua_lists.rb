class AddReturnDateAndPurgedAtToDuaLists < ActiveRecord::Migration[8.1]
  def change
    add_column :dua_lists, :return_date, :date
    add_column :dua_lists, :duas_purged_at, :datetime
  end
end
