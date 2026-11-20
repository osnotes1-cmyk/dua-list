# A pilgrim's private journal: only the author can read it. Never deleted with a trip.
class JournalEntry < ApplicationRecord
  belongs_to :user

  after_create_commit { UsageCount.bump!("journal_entry") }

  normalizes :body, with: ->(b) { b.strip }

  validates :entry_date, presence: true
  validates :body, presence: true, length: { maximum: 20_000 }

  scope :newest_first, -> { order(entry_date: :desc, created_at: :desc) }

  # "Umrah, day 3" when the entry falls inside one of the author's trips
  def day_label
    user.dua_lists.where.not(trip_date: nil).where.not(return_date: nil)
        .detect { |list| list.day_label_for(entry_date) }
        &.day_label_for(entry_date)
  end
end
