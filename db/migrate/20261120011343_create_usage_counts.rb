# Daily totals of what happens on the site (lists made, duas sent, duas made…).
# Only a date, an event name and a number: no people, no text. Totals survive
# the post-trip deletion of duas, so the owner can still see how the site is used.
class CreateUsageCounts < ActiveRecord::Migration[8.1]
  def up
    create_table :usage_counts do |t|
      t.date :day, null: false
      t.string :event, null: false
      t.integer :count, null: false, default: 0
    end
    add_index :usage_counts, [ :day, :event ], unique: true

    backfill
  end

  def down
    drop_table :usage_counts
  end

  private

  # Count what's already in the database so the totals start from launch, not today.
  def backfill
    tally = Hash.new(0)
    add = ->(sql, event) { select_values(sql).each { |d| tally[[ d.to_s[0, 10], event ]] += 1 } }

    add.("SELECT created_at FROM users", "account_created")
    add.("SELECT created_at FROM dua_lists", "list_created")
    add.("SELECT created_at FROM dua_requests", "dua_received")
    add.("SELECT created_at FROM dua_requests WHERE anonymous = 1", "dua_received_anonymous")
    add.("SELECT created_at FROM dua_requests WHERE submitter_email IS NOT NULL OR submitter_phone IS NOT NULL", "dua_asked_to_be_told")
    add.("SELECT completed_at FROM dua_requests WHERE status = 1 AND completed_at IS NOT NULL", "dua_made")
    add.("SELECT created_at FROM notes", "note_received")
    add.("SELECT created_at FROM journal_entries", "journal_entry")

    tally.each do |(day, event), count|
      execute "INSERT INTO usage_counts (day, event, count) VALUES (#{quote(day)}, #{quote(event)}, #{count.to_i})"
    end
  end
end
