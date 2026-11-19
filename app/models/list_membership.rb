# A co-pilgrim who can see a list and mark its duas as made.
class ListMembership < ApplicationRecord
  belongs_to :dua_list
  belongs_to :user

  validates :user_id, uniqueness: { scope: :dua_list_id, message: "is already on this list" }
  validate :not_the_owner

  private

  def not_the_owner
    errors.add(:user, "already owns this list") if dua_list && user_id == dua_list.user_id
  end
end
