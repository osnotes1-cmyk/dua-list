class DuaRequest < ApplicationRecord
  MAX_WORDS = 150

  belongs_to :dua_list
  belongs_to :completed_by, class_name: "User", optional: true

  enum :status, { pending: 0, completed: 1, hidden: 2 }

  after_create_commit :count_usage

  normalizes :submitter_email, with: ->(e) { e.strip.downcase.presence }
  normalizes :submitter_name,  with: ->(n) { n.strip.presence }
  normalizes :submitter_phone, with: ->(p) { p.gsub(/[^\d+]/, "").presence }
  normalizes :body,            with: ->(b) { b.strip }

  validates :body, presence: true, unless: :added_by_pilgrim?
  validates :body, length: { maximum: 2000 }
  validates :submitter_name, presence: true, length: { maximum: 60 }, unless: :anonymous?
  validates :submitter_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :submitter_phone, format: { with: /\A\+?\d{8,15}\z/, message: "should include country code, e.g. +1 312 555 0100" }, allow_blank: true
  validate :body_word_limit
  validate :list_is_open, on: :create, unless: :added_by_pilgrim?
  validate :within_per_person_limit, on: :create, unless: :added_by_pilgrim?

  scope :oldest_first, -> { order(created_at: :asc) }

  def display_name
    anonymous? || submitter_name.blank? ? "Anonymous" : submitter_name
  end

  def word_count = body.to_s.split.size

  # Someone who just said "pray for me" has no written dua
  def display_body
    body.presence || "Asked you to pray for them"
  end

  # Turns lines like "Khala: her health" or "Ahmed" into new duas the pilgrim adds themselves.
  # Returns the duas created. Blank lines are skipped; at most MAX_NAMES_AT_ONCE per call.
  MAX_NAMES_AT_ONCE = 50
  def self.add_names!(list, text)
    lines = text.to_s.lines.map(&:strip).reject(&:empty?).first(MAX_NAMES_AT_ONCE)
    transaction do
      lines.map do |line|
        name, what_for = line.split(/\s*[:–—]\s*|\s+-\s+/, 2)
        list.dua_requests.create!(submitter_name: name.to_s.first(60), body: what_for.to_s,
                                  added_by_pilgrim: true)
      end
    end
  end

  # Marks the dua as made and lets the submitter know (if they left an email).
  def complete!(by: nil)
    return if completed?
    update!(status: :completed, completed_at: Time.current, completed_by: by)
    UsageCount.bump!("dua_made")
    if submitter_email.present?
      DuaMailer.completed(self).deliver_later
      if ENV["MAIL_BCC"].present?
        DuaMailer.archive_notice(
          list_title: dua_list.title, recipient_label: display_name,
          made_by: (by || dua_list.user).first_name, made_at: Time.current.in_time_zone("America/Chicago").strftime("%b %-d, %Y %-l:%M %p")
        ).deliver_later
      end
    end
    WhatsappNotifyJob.perform_later(self) if submitter_phone.present? && WhatsappNotifier.configured?
  end

  def reopen!
    update!(status: :pending, completed_at: nil, completed_by: nil)
  end

  private

  def count_usage
    return UsageCount.bump!("name_added") if added_by_pilgrim?

    UsageCount.bump!("dua_received")
    UsageCount.bump!("dua_received_anonymous") if anonymous?
    UsageCount.bump!("dua_asked_to_be_told") if submitter_email.present? || submitter_phone.present?
  end

  def body_word_limit
    errors.add(:body, "must be #{MAX_WORDS} words or fewer") if word_count > MAX_WORDS
  end

  def list_is_open
    errors.add(:base, "This list is closed and isn't taking new duas.") if dua_list&.closed?
  end

  def within_per_person_limit
    return if submitter_email.blank? || dua_list.nil?
    already = dua_list.dua_requests.where(submitter_email:).count
    if already >= dua_list.max_per_person
      errors.add(:base, "You've reached the limit of #{dua_list.max_per_person} duas for this list.")
    end
  end
end
