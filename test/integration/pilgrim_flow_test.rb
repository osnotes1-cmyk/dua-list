require "test_helper"

class PilgrimFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "sign up, create a list, collect a dua, mark it made" do
    post registration_path, params: { user: { name: "Yusuf Ali", email_address: "yusuf@example.com", password: "supersecret" } }
    assert_redirected_to new_dua_list_path

    post dua_lists_path, params: { dua_list: { title: "Umrah Dec", trip_type: "umrah", max_per_person: 3 } }
    list = DuaList.find_by!(title: "Umrah Dec")
    assert_redirected_to dua_list_path(list)
    follow_redirect!
    assert_select "input[value=?]", share_url(list.slug)
    assert_select "a[href^='https://wa.me/']"

    # Someone with the link, not signed in
    delete session_path
    get share_path(list.slug)
    assert_response :success
    assert_select "h1", /Share a dua with Yusuf/

    post share_path(list.slug), params: { dua_request: { submitter_name: "Khala", submitter_email: "khala@example.com", body: "Pray for my son's health." } }
    assert_redirected_to share_thanks_path(list.slug, emailed: true)
    follow_redirect!
    assert_select "h1", "JazakAllah khair"

    # Pilgrim signs back in and marks it done
    sign_in User.find_by!(email_address: "yusuf@example.com"), password: "supersecret"
    get dua_list_path(list)
    assert_select ".dua-body", /son's health/

    assert_select ".offline-tip summary", /works without signal/
    req = list.dua_requests.last
    assert_enqueued_emails 1 do
      patch complete_dua_list_dua_request_path(list, req)
    end
    assert req.reload.completed?
  end

  test "invalid submission re-renders with errors" do
    post share_path(dua_lists(:umrah).slug), params: { dua_request: { submitter_name: "", body: "" } }
    assert_response :unprocessable_entity
    assert_select ".errors"
  end

  test "closed list shows a closed message and rejects posts" do
    get share_path(dua_lists(:closed).slug)
    assert_select ".card", /isn't taking new duas/
    post share_path(dua_lists(:closed).slug), params: { dua_request: { submitter_name: "X", body: "Dua" } }
    assert_response :unprocessable_entity
  end

  test "strangers cannot see someone else's list or its duas" do
    sign_in users(:stranger)
    get dua_list_path(dua_lists(:umrah))
    assert_response :not_found
    patch complete_dua_list_dua_request_path(dua_lists(:umrah), dua_requests(:health))
    assert_response :not_found
    assert dua_requests(:health).reload.pending?
  end

  test "must sign in to view lists" do
    get dua_lists_path
    assert_redirected_to new_session_path
  end

  test "co-pilgrim can read and complete but not edit or delete" do
    list = dua_lists(:umrah)
    sign_in users(:osama)
    post dua_list_list_memberships_path(list), params: { email_address: "fatima@example.com" }
    assert list.co_pilgrims.include?(users(:fatima))
    delete session_path

    sign_in users(:fatima)
    get dua_lists_path
    assert_select ".list-card", /shared by Osama/
    get dua_list_path(list)
    assert_response :success
    patch complete_dua_list_dua_request_path(list, dua_requests(:health))
    assert dua_requests(:health).reload.completed?
    assert_equal users(:fatima), dua_requests(:health).completed_by

    delete dua_list_path(list)
    assert_redirected_to dua_list_path(list)
    assert DuaList.exists?(list.id)
  end

  test "adding a co-pilgrim without an account explains what to do" do
    sign_in users(:osama)
    post dua_list_list_memberships_path(dua_lists(:umrah)), params: { email_address: "nobody@example.com" }
    follow_redirect!
    assert_select ".flash-alert", /Ask them to sign up/
  end

  test "tawaf mode lists pending duas and accepts JSON completion (offline sync)" do
    list = dua_lists(:umrah)
    sign_in users(:osama)
    get tawaf_dua_list_path(list)
    assert_response :success
    assert_select ".tawaf-card", 2
    assert_select ".tawaf-text", /اللهم اغفر لي/

    patch complete_dua_list_dua_request_path(list, dua_requests(:anon)), as: :json
    assert_response :success
    assert_equal "completed", response.parsed_body["status"]
  end

  test "owner can close and reopen a list" do
    list = dua_lists(:umrah)
    sign_in users(:osama)
    patch close_dua_list_path(list)
    assert list.reload.closed?
    patch reopen_dua_list_path(list)
    assert list.reload.open?
  end

  test "home redirects signed-in pilgrims to their lists" do
    get root_path
    assert_response :success
    sign_in users(:osama)
    get root_path
    assert_redirected_to dua_lists_path
  end

  test "pilgrim's story shows on the share page" do
    list = dua_lists(:umrah)
    sign_in users(:osama)
    patch dua_list_path(list), params: { dua_list: { story: "This is my first Umrah.\n\nI'm hoping to come back changed." } }
    delete session_path

    get share_path(list.slug)
    assert_select ".story-title", "Osama's story"
    assert_select ".story-body p", 2
  end

  test "share page has no story section when none is written" do
    get share_path(dua_lists(:umrah).slug)
    assert_select ".story", 0
  end

  test "find a list by exact email goes straight to the share page" do
    get find_path(q: " OSAMA@example.com ")
    assert_redirected_to share_path(dua_lists(:umrah).slug)
  end

  test "find a list by phone, however it's typed" do
    users(:osama).update!(phone: "+1 (312) 555-0100")
    get find_path(q: "312.555.0100")
    assert_redirected_to share_path(dua_lists(:umrah).slug)
  end

  test "find shows a choice when the pilgrim has several open lists" do
    users(:osama).dua_lists.create!(title: "Hajj 2027", trip_type: "hajj")
    get find_path(q: "osama@example.com")
    assert_response :success
    assert_select ".result", 2
  end

  test "find ignores closed and unfindable lists and never searches by name" do
    dua_lists(:umrah).update!(findable: false)
    get find_path(q: "osama@example.com")
    assert_select "h1", "No open list found"
    get find_path(q: "Osama")
    assert_select "h1", "No open list found"
  end

  test "pilgrim can add a phone number in account settings" do
    sign_in users(:osama)
    patch account_path, params: { user: { name: "Osama S", phone: "312-555-0100" } }
    assert_redirected_to dua_lists_path
    assert_equal "3125550100", users(:osama).reload.phone
  end

  test "someone can leave a note instead of a dua" do
    list = dua_lists(:umrah)
    get share_path(list.slug, leave: "note")
    assert_select ".leave-choice a.active", "Leave a note or tip"
    assert_difference -> { list.notes.count } do
      post share_notes_path(list.slug), params: { note: { author_name: "Sara", body: "Go to the Haram for Fajr, it's calmest then." } }
    end
    assert_redirected_to share_thanks_path(list.slug, kind: "note")
    follow_redirect!
    assert_select "p", /will see your note/
  end

  test "an empty note re-renders the note form with errors" do
    post share_notes_path(dua_lists(:umrah).slug), params: { note: { author_name: "", body: "" } }
    assert_response :unprocessable_entity
    assert_select ".leave-choice a.active", "Leave a note or tip"
    assert_select ".errors"
  end

  test "notes appear in their own tab, not in tawaf mode" do
    list = dua_lists(:umrah)
    sign_in users(:osama)
    get dua_list_path(list, filter: "notes")
    assert_select ".note-card .dua-body", /foldable prayer mat/
    get tawaf_dua_list_path(list)
    assert_select ".tawaf-text", text: /prayer mat/, count: 0
    delete dua_list_note_path(list, notes(:packing))
    assert_not Note.exists?(notes(:packing).id)
  end

  test "strangers can't delete notes" do
    sign_in users(:stranger)
    delete dua_list_note_path(dua_lists(:umrah), notes(:packing))
    assert_response :not_found
    assert Note.exists?(notes(:packing).id)
  end
end
