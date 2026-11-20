class DuaList < ApplicationRecord
  TRIP_TYPES = {
    "umrah" => "Umrah",
    "hajj"  => "Hajj"
  }.freeze

  belongs_to :user
  has_many :dua_requests, dependent: :destroy
  has_many :notes, dependent: :destroy
  has_many :list_memberships, dependent: :destroy
  has_many :co_pilgrims, through: :list_memberships, source: :user

  after_create_commit { UsageCount.bump!("list_created") }

  normalizes :title, with: ->(t) { t.strip }

  validates :title, presence: true, length: { maximum: 80 }
  validates :trip_type, inclusion: { in: TRIP_TYPES.keys }
  validates :slug, presence: true, uniqueness: true
  validates :max_per_person, numericality: { only_integer: true, in: 1..20 }
  validates :message, length: { maximum: 500 }
  validates :story, length: { maximum: 5000 }
  validates :trip_date, presence: true
  validates :return_date, presence: true
  validate :return_after_departure

  # Lists whose trip is over and whose duas haven't been deleted yet.
  # Duas are deleted the day after the pilgrim gets back.
  scope :due_for_purge, -> { where(duas_purged_at: nil).where(return_date: ...Date.current) }

  before_validation :assign_slug, on: :create

  scope :newest_first, -> { order(created_at: :desc) }

  def to_param = slug

  def owned_by?(someone) = user_id == someone&.id

  def pilgrim_names
    ([ user ] + co_pilgrims.to_a).map(&:first_name).to_sentence
  end

  def trip_label = TRIP_TYPES.fetch(trip_type, "Trip")

  def open?
    return false if trip_over?
    closes_at.nil? || closes_at.future?
  end

  def trip_over? = return_date.present? && return_date < Date.current

  # The day duas are permanently deleted
  def purge_on = return_date&.next_day

  def duas_purged? = duas_purged_at.present?

  # Deletes every dua on the list for good and closes it. Notes are kept.
  def purge_duas!
    transaction do
      dua_requests.delete_all
      update_columns(duas_purged_at: Time.current, closes_at: closes_at || Time.current)
    end
  end

  # "Umrah, day 3" for a date inside the trip, nil otherwise
  def day_label_for(date)
    return unless trip_date && return_date && date.between?(trip_date, return_date)
    "#{trip_label}, day #{(date - trip_date).to_i + 1}"
  end

  def closed? = !open?

  def visible_requests = dua_requests.where.not(status: :hidden)

  def progress
    total = visible_requests.count
    done  = dua_requests.completed.count
    { total:, done:, percent: total.zero? ? 0 : (done * 100.0 / total).round }
  end

  private

  def return_after_departure
    return unless trip_date && return_date
    errors.add(:return_date, "must be on or after the day you leave") if return_date < trip_date
  end

  # e.g. "umrah-with-family-k3x9p" — readable but not guessable
  def assign_slug
    return if slug.present?
    base = title.to_s.parameterize.first(40).presence || "duas"
    loop do
      self.slug = "#{base}-#{SecureRandom.alphanumeric(5).downcase}"
      break unless DuaList.exists?(slug:)
    end
  end
end
