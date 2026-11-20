# A message for the pilgrim that isn't a dua: a tip, encouragement, advice.
class Note < ApplicationRecord
  MAX_WORDS = 250

  belongs_to :dua_list

  after_create_commit { UsageCount.bump!("note_received") }

  normalizes :author_name, with: ->(n) { n.strip.presence }
  normalizes :body,        with: ->(b) { b.strip }

  validates :body, presence: true, length: { maximum: 3000 }
  validates :author_name, presence: true, length: { maximum: 60 }, unless: :anonymous?
  validate :body_word_limit
  validate :list_is_open, on: :create

  scope :newest_first, -> { order(created_at: :desc) }

  def display_name
    anonymous? || author_name.blank? ? "Anonymous" : author_name
  end

  private

  def body_word_limit
    errors.add(:body, "must be #{MAX_WORDS} words or fewer") if body.to_s.split.size > MAX_WORDS
  end

  def list_is_open
    errors.add(:base, "This list is closed and isn't taking new notes.") if dua_list&.closed?
  end
end
