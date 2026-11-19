# Runs daily. Once a trip is over, its duas are permanently deleted.
# Notes people left, and the pilgrim's own journal, are kept.
# SQLite's secure_delete (config/database.yml) zeroes the deleted rows on disk.
class PurgeFinishedTripsJob < ApplicationJob
  queue_as :default

  def perform
    DuaList.due_for_purge.find_each(&:purge_duas!)
  end
end
