require "test_helper"

class CounterTest < ActionDispatch::IntegrationTest
  test "anyone can open the round counter, no account needed" do
    get counter_path
    assert_response :success
    assert_select "[data-controller=rounds][data-rounds-keep-awake-value=true]"
    assert_select "button[data-kind=tawaf]"
    assert_select "button[data-kind=sai]"
    assert_select ".counter-tap[data-action='rounds#add']"
  end

  test "tawaf mode has the round strip and a link to the full counter" do
    sign_in users(:osama)
    get tawaf_dua_list_path(dua_lists(:umrah))
    assert_select ".rounds-strip[data-controller=rounds][data-rounds-kind-value=tawaf]"
    assert_select ".tawaf-guide-link a[href=?]", counter_path
  end
end
