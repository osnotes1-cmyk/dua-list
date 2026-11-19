class DuaList < ApplicationRecord
  TRIP_TYPES = {
    "umrah"    => "Umrah",
    "hajj"     => "Hajj",
    "ramadan"  => "Ramadan",
    "travel"   => "Travel",
    "other"    => "Other"
  }.freeze

  belongs_to :user
  has_many :dua_requests, dependent: :destroy
  has_many :list_memberships, dependent: :destroy
  has_many :co_pilgrims, through: :list_memberships, source: :user

  normalizes :title, with: ->(t) { t.strip }

  validates :title, presence: true, length: { maximum: 80 }
  validates :trip_type, inclusion: { in: TRIP_TYPES.keys }
  validates :slug, presence: true, uniqueness: true
  validates :max_per_person, numericality: { only_integer: true, in: 1..20 }
  validates :message, length: { maximum: 500 }
  validates :story, length: { maximum: 5000 }

  before_validation :assign_slug, on: :create

  scope :newest_first, -> { order(created_at: :desc) }

  def to_param = slug

  def owned_by?(someone) = user_id == someone&.id

  def pilgrim_names
    ([ user ] + co_pilgrims.to_a).map(&:first_name).to_sentence
  end

  def trip_label = TRIP_TYPES.fetch(trip_type, "Trip")

  def open?
    closes_at.nil? || closes_at.future?
  end

  def closed? = !open?

  def visible_requests = dua_requests.where.not(status: :hidden)

  def progress
    total = visible_requests.count
    done  = dua_requests.completed.count
    { total:, done:, percent: total.zero? ? 0 : (done * 100.0 / total).round }
  end

  private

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
