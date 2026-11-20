require "test_helper"

class StatsTest < ActionDispatch::IntegrationTest
  setup { ENV["ADMIN_EMAILS"] = "osama@example.com" }
  teardown { ENV.delete("ADMIN_EMAILS") }

  test "stats page is hidden from visitors and other accounts" do
    get stats_path
    assert_response :not_found
    sign_in users(:fatima)
    get stats_path
    assert_response :not_found
  end

  test "the owner sees totals but never dua text, names or emails" do
    list = dua_lists(:umrah)
    post share_path(list.slug), params: { dua_request: { submitter_name: "Maryam Ali", submitter_email: "maryam@example.com",
                                                         body: "Please pray my mother recovers fully" } }
    sign_in users(:osama)
    get stats_path
    assert_response :success
    assert_select "meta[name=robots][content*=noindex]"
    assert_select ".stat-l", /Duas received/
    assert_no_match(/Maryam|maryam@example.com|mother recovers/, response.body)
  end

  test "events are counted by day and survive deleting the duas" do
    list = dua_lists(:umrah)
    assert_difference -> { UsageCount.totals["dua_received"] }, 1 do
      assert_difference -> { UsageCount.totals["dua_asked_to_be_told"] }, 1 do
        post share_path(list.slug), params: { dua_request: { submitter_name: "Ali", submitter_email: "ali@example.com", body: "Ease for my family" } }
      end
    end
    dua = list.dua_requests.order(:id).last
    assert_difference -> { UsageCount.totals["dua_made"] }, 1 do
      dua.complete!
    end
    list.purge_duas!
    assert_equal 0, list.dua_requests.count
    assert UsageCount.totals["dua_received"] >= 1
    assert_equal 1, UsageCount.where(day: Date.current, event: "dua_made").sum(:count)
  end

  test "a failing tally never breaks the action that triggered it" do
    UsageCount.singleton_class.alias_method :original_upsert, :upsert
    UsageCount.define_singleton_method(:upsert) { |*, **| raise ActiveRecord::StatementInvalid, "boom" }
    assert_nothing_raised { UsageCount.bump!("find_search") }
  ensure
    UsageCount.singleton_class.alias_method :upsert, :original_upsert
  end
end
