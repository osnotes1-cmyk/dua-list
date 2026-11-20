class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :dua_lists, dependent: :destroy
  has_many :journal_entries, dependent: :destroy
  has_many :list_memberships, dependent: :destroy
  has_many :shared_dua_lists, through: :list_memberships, source: :dua_list

  after_create_commit { UsageCount.bump!("account_created") }

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :phone, with: ->(p) { p.gsub(/[^\d+]/, "").presence }

  validates :name, presence: true, length: { maximum: 60 }
  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validates :phone, format: { with: /\A\+?\d{7,15}\z/, message: "should be digits, with country code if outside the US" }, allow_blank: true

  # Matches a phone number however it was typed: compares the last 10 digits.
  def self.with_phone(raw)
    digits = raw.to_s.gsub(/\D/, "")
    return none if digits.length < 7
    where("phone LIKE ?", "%#{sanitize_sql_like(digits.last(10))}")
  end

  # Lists this user owns or is a co-pilgrim on
  def accessible_dua_lists
    DuaList.where(user_id: id).or(DuaList.where(id: list_memberships.select(:dua_list_id)))
  end

  def first_name
    name.to_s.split.first
  end
end
