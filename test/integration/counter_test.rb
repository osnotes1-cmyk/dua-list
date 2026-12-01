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
    assert_select ".tawaf[data-controller~=rounds][data-rounds-hideable-value=true][data-rounds-keep-awake-value=true]"
    assert_select ".rounds-panel button.rounds-bar[data-action='rounds#add']"
    assert_select ".rounds-panel [data-kind=sai]"
    assert_select ".rounds-hint[data-show-for=tawaf] .rounds-hint-ar[lang=ar]"
    assert_select ".rounds-finished [data-action='rounds#startSai']"
    assert_select ".round-flash[data-rounds-target=flash]"
    assert_select ".tawaf-guide-link a[href=?]", counter_path
  end

  test "the list page says tawaf mode includes the round counter" do
    sign_in users(:osama)
    list = dua_lists(:umrah)
    list.dua_requests.create!(submitter_name: "Sara", body: "Ease in my studies")
    get dua_list_path(list)
    assert_match "with a round counter for tawaf and sa'i", response.body
  end
end
