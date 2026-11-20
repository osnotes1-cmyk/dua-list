require "test_helper"

class AddedNamesTest < ActionDispatch::IntegrationTest
  setup { @list = dua_lists(:umrah) }

  test "pilgrim adds people who asked in person, with or without what it's for" do
    sign_in users(:osama)
    assert_difference -> { @list.dua_requests.where(added_by_pilgrim: true).count }, 3 do
      post dua_list_dua_requests_path(@list), params: { names: "Khala: her health\n\nAhmed\nSara – her exams\n" }
    end
    assert_redirected_to dua_list_path(@list)
    follow_redirect!
    assert_match "Added Khala, Ahmed, and Sara", response.body

    khala, ahmed, sara = @list.dua_requests.where(added_by_pilgrim: true).order(:id).last(3)
    assert_equal [ "Khala", "her health" ], [ khala.submitter_name, khala.body ]
    assert_equal "Asked you to pray for them", ahmed.display_body
    assert_equal "her exams", sara.body
    assert_select ".pill-added", minimum: 3

    get tawaf_dua_list_path(@list)
    assert_select ".tawaf-text-general", "Asked you to pray for them"
  end

  test "added names don't count as duas sent by others" do
    sign_in users(:osama)
    assert_no_difference -> { UsageCount.totals["dua_received"] } do
      assert_difference -> { UsageCount.totals["name_added"] }, 2 do
        post dua_list_dua_requests_path(@list), params: { names: "Omar\nEmaan" }
      end
    end
  end

  test "works on a closed list, but not after the trip's duas are deleted" do
    sign_in users(:osama)
    @list.update!(closes_at: 1.day.ago)
    assert_difference -> { @list.dua_requests.count }, 1 do
      post dua_list_dua_requests_path(@list), params: { names: "Bilal" }
    end
    @list.purge_duas!
    assert_no_difference -> { DuaRequest.count } do
      post dua_list_dua_requests_path(@list), params: { names: "Late name" }
    end
  end

  test "strangers can't add names to someone else's list" do
    sign_in users(:stranger)
    post dua_list_dua_requests_path(@list), params: { names: "Spam" }
    assert_response :not_found
  end
end
