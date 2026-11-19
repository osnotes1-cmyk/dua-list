require "test_helper"

class PurgeFinishedTripsJobTest < ActiveJob::TestCase
  test "deletes duas the day after the trip ends, but keeps notes and journals" do
    list = dua_lists(:umrah)
    list.update!(trip_date: 12.days.ago, return_date: 1.day.ago)
    journal_count = JournalEntry.count

    PurgeFinishedTripsJob.perform_now

    assert_equal 0, list.dua_requests.count
    assert list.reload.duas_purged?
    assert list.closed?
    assert Note.exists?(notes(:packing).id)
    assert_equal journal_count, JournalEntry.count
  end

  test "leaves lists alone until the trip is over" do
    list = dua_lists(:umrah)
    list.update!(trip_date: 5.days.ago, return_date: Date.current)

    PurgeFinishedTripsJob.perform_now

    assert list.dua_requests.any?
    assert_not list.reload.duas_purged?
  end

  test "the database overwrites deleted data instead of leaving it in the file" do
    assert_equal 1, DuaRequest.connection.select_value("PRAGMA secure_delete")
  end
end

