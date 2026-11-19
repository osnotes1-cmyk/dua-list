# Private, day-by-day journal. Only the signed-in author ever sees their entries.
class JournalEntriesController < ApplicationController
  before_action :set_entry, only: %i[edit update destroy]

  def index
    @entry   = Current.user.journal_entries.new(entry_date: Date.current)
    @entries = Current.user.journal_entries.newest_first.group_by(&:entry_date)
  end

  def create
    @entry = Current.user.journal_entries.new(entry_params)
    if @entry.save
      redirect_to journal_entries_path(anchor: "day-#{@entry.entry_date}"), notice: "Saved to your journal."
    else
      @entries = Current.user.journal_entries.newest_first.group_by(&:entry_date)
      render :index, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @entry.update(entry_params)
      redirect_to journal_entries_path(anchor: "day-#{@entry.entry_date}"), notice: "Entry updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @entry.destroy
    redirect_to journal_entries_path, notice: "Entry deleted."
  end

  private

  def set_entry
    @entry = Current.user.journal_entries.find(params[:id])
  end

  def entry_params
    params.expect(journal_entry: %i[entry_date body])
  end
end
