# A daily tally of one kind of event. Holds no personal data: just a day,
# an event name and a number. Used by the owner-only stats page.
class UsageCount < ApplicationRecord
  EVENTS = {
    "account_created"        => "Accounts created",
    "list_created"           => "Lists created",
    "dua_received"           => "Duas received",
    "dua_received_anonymous" => "Sent anonymously",
    "dua_asked_to_be_told"   => "Asked to be told when made",
    "dua_made"               => "Duas made",
    "name_added"             => "Names added by pilgrims",
    "note_received"          => "Notes received",
    "journal_entry"          => "Journal entries",
    "find_search"            => "Find-a-list searches"
  }.freeze

  validates :event, inclusion: { in: EVENTS.keys }

  def self.bump!(event, day: Date.current)
    raise ArgumentError, "unknown event #{event}" unless EVENTS.key?(event)
    upsert({ day: day, event: event, count: 1 },
           unique_by: %i[day event],
           on_duplicate: Arel.sql("count = usage_counts.count + 1"))
  rescue ActiveRecord::ActiveRecordError => e
    # Stats must never break sending a dua or making a list
    Rails.logger.warn("[usage] #{event}: #{e.message}")
  end

  def self.totals(since: nil)
    scope = since ? where(day: since..) : all
    scope.group(:event).sum(:count).tap { |h| h.default = 0 }
  end
end
