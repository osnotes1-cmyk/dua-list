require "test_helper"

class DuaListTest < ActiveSupport::TestCase
  test "generates a readable, unique share slug" do
    list = users(:osama).dua_lists.create!(title: "Hajj 2027!", trip_type: "hajj", trip_date: 1.month.from_now, return_date: 1.month.from_now + 10.days)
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

  test "needs leaving and coming-back dates, in order" do
    list = users(:osama).dua_lists.new(title: "Umrah", trip_type: "umrah", trip_date: Date.current, return_date: Date.yesterday)
    assert_not list.valid?
    assert list.errors[:return_date].any?
  end

  test "the list closes once the trip is over" do
    list = dua_lists(:umrah)
    list.update!(trip_date: 10.days.ago, return_date: 2.days.ago)
    assert list.trip_over?
    assert list.closed?
  end

  test "labels days inside the trip" do
    list = dua_lists(:umrah)
    assert_equal "Umrah, day 3", list.day_label_for(list.trip_date + 2)
    assert_nil list.day_label_for(list.return_date + 1)
  end
end
