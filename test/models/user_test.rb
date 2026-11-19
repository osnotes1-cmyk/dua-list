require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes email and requires a name" do
    user = User.new(name: "", email_address: " New@Example.COM ", password: "longenough")
    assert_equal "new@example.com", user.email_address
    assert_not user.valid?
    assert user.errors[:name].any?
  end

  test "accessible lists include shared ones" do
    list = dua_lists(:umrah)
    list.list_memberships.create!(user: users(:fatima))
    assert_includes users(:fatima).accessible_dua_lists, list
    assert_not_includes users(:stranger).accessible_dua_lists, list
  end
end
