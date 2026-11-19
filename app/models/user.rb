class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :dua_lists, dependent: :destroy
  has_many :list_memberships, dependent: :destroy
  has_many :shared_dua_lists, through: :list_memberships, source: :dua_list

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true, length: { maximum: 60 }
  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true

  # Lists this user owns or is a co-pilgrim on
  def accessible_dua_lists
    DuaList.where(user_id: id).or(DuaList.where(id: list_memberships.select(:dua_list_id)))
  end

  def first_name
    name.to_s.split.first
  end
end
