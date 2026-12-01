require "test_helper"

class NusukTest < ActionDispatch::IntegrationTest
  IPHONE  = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148 Safari/604.1"
  ANDROID = "Mozilla/5.0 (Linux; Android 15; Pixel 9) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36"

  test "an upcoming Umrah list shows the Nusuk checklist with the Umrah permit" do
    sign_in users(:osama)
    get dua_list_path(dua_lists(:umrah))
    assert_select ".nusuk[data-controller=checklist]"
    assert_select ".nusuk-list input[data-key=permit]"
    assert_select ".nusuk-list input[data-key=rawdah]"
    assert_match "isn't affiliated with Nusuk", response.body
  end

  test "the checklist is gone once the trip is over" do
    list = dua_lists(:umrah)
    list.update_columns(trip_date: 20.days.ago.to_date, return_date: 10.days.ago.to_date)
    sign_in users(:osama)
    get dua_list_path(list)
    assert_select ".nusuk", 0
  end

  test "Nusuk links go to the right store for the phone" do
    get guide_path, headers: { "User-Agent" => IPHONE }
    assert_select "a[href='#{NusukHelper::NUSUK_IOS}'][target=_blank]", minimum: 2
    get guide_path, headers: { "User-Agent" => ANDROID }
    assert_select "a[href='#{NusukHelper::NUSUK_ANDROID}']", minimum: 2
    get guide_path
    assert_select "a[href='#{NusukHelper::NUSUK_WEB}']", minimum: 2
  end
end
