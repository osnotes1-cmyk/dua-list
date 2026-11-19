require "test_helper"

class DuaListTest < ActiveSupport::TestCase
  test "generates a readable, unique share slug" do
    list = users(:osama).dua_lists.create!(title: "Hajj 2027!", trip_type: "hajj")
    assert_match(/\Ahajj-2027-[a-z0-9]{5}\z/, list.slug)
    assert_equal list.slug, list.to_param
  end

  test "open and closed" do
    assert dua_lists(:umrah).open?
    assert dua_lists(:closed).closed?
  end

  test "progress ignores hidden duas" do
    list = dua_lists(:umrah)
    dua_requests(:health).complete!
    dua_requests(:anon).hidden!
    assert_equal({ total: 1, done: 1, percent: 100 }, list.progress)
  end
end
