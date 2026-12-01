require "test_helper"

class PilgrimFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  test "sign up, create a list, collect a dua, mark it made" do
    post registration_path, params: { user: { name: "Yusuf Ali", email_address: "yusuf@example.com", password: "supersecret" } }
    assert_redirected_to new_dua_list_path

    post dua_lists_path, params: { dua_list: { title: "Umrah Dec", trip_type: "umrah", max_per_person: 3, trip_date: 1.month.from_now.to_date, return_date: (1.month.from_now + 9.days).to_date } }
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
    users(:osama).dua_lists.create!(title: "Hajj 2027", trip_type: "hajj", trip_date: 1.month.from_now, return_date: 1.month.from_now + 10.days)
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

  test "share page tells people when duas will be deleted" do
    list = dua_lists(:umrah)
    get share_path(list.slug)
    assert_select "p", /permanently deleted on #{list.purge_on.strftime("%B %-d")}/
  end

  test "about page explains the app" do
    get about_path
    assert_response :success
    assert_select "h1", "About Tawaf Duas"
    assert_select "a.star-home[href='/']"
    assert_select ".about-list li", /Google Forms/
  end

  test "journal: write, edit and delete entries, labelled by trip day" do
    sign_in users(:osama)
    list = dua_lists(:umrah)
    post journal_entries_path, params: { journal_entry: { entry_date: list.trip_date + 1, body: "Sa'i was harder than I expected." } }
    entry = JournalEntry.last
    assert_redirected_to journal_entries_path(anchor: "day-#{entry.entry_date}")
    follow_redirect!
    assert_select ".journal-day .pill", "Umrah, day 2"
    assert_select ".dua-body", /harder than I expected/

    patch journal_entry_path(entry), params: { journal_entry: { body: "Sa'i was beautiful." } }
    assert_equal "Sa'i was beautiful.", entry.reload.body
    delete journal_entry_path(entry)
    assert_not JournalEntry.exists?(entry.id)
  end

  test "journals are private to their author" do
    sign_in users(:fatima)
    get journal_entries_path
    assert_select ".dua-body", text: /Kaaba for the first time/, count: 0
    get edit_journal_entry_path(journal_entries(:first))
    assert_response :not_found
  end

  test "after the trip the pilgrim sees that duas were deleted and notes kept" do
    list = dua_lists(:umrah)
    list.update!(trip_date: 12.days.ago, return_date: 1.day.ago)
    list.purge_duas!
    sign_in users(:osama)
    get dua_list_path(list)
    assert_select ".card", /duas have been deleted/
    get share_path(list.slug)
    assert_select ".card", /closed/
  end

  test "legal pages and footer notice" do
    get terms_path
    assert_select "h1", "Terms of Use"
    assert_select "li", /imitates the look, name, or features/
    get privacy_path
    assert_select "h1", "Privacy Policy"
    assert_select ".copyright", /© #{Date.current.year} Tawaf Duas™/
    assert_no_match(/Osama/, response.body)
    get share_path(dua_lists(:umrah).slug)
    assert_select ".hint a[href=?]", terms_path
  end

  test "contact form emails the owner without publishing an address" do
    get new_contact_path
    assert_response :success
    assert_enqueued_emails 1 do
      post contact_path, params: { contact: { name: "Aisha", email: "aisha@example.com", topic: "General question", message: "Salaam!" } }
    end
    assert_redirected_to about_path
  end

  test "contact form rejects missing email and quietly drops bots" do
    post contact_path, params: { contact: { email: "nope", message: "" } }
    assert_response :unprocessable_entity
    assert_no_enqueued_emails do
      post contact_path, params: { contact: { email: "bot@example.com", message: "buy", website: "spam.example" } }
    end
  end

  test "a user can delete their account and everything in it" do
    sign_in users(:osama)
    list_ids = users(:osama).dua_lists.ids
    delete account_path
    assert_redirected_to root_path
    assert_not User.exists?(users(:osama).id)
    assert_equal 0, DuaList.where(id: list_ids).count
    assert_equal 0, DuaRequest.where(dua_list_id: list_ids).count
    assert_equal 0, JournalEntry.where(user_id: users(:osama).id).count
  end

  test "share page shows the email and anonymous options up front" do
    get share_path(dua_lists(:umrah).slug)
    assert_select ".option-email label", /Email me when my dua is made/
    assert_select ".option-email input[type=email]"
    assert_select "details input[type=email]", 0
    assert_select ".option strong", { text: "Send anonymously", count: 2 }
  end

  test "link previews use the Tawaf Duas image and a personal title on share pages" do
    get root_path
    assert_select "meta[property='og:image'][content*='/tawaf-preview.png']"
    assert_select "meta[property='og:title'][content='Tawaf Duas']"
    get share_path(dua_lists(:umrah).slug)
    assert_select "meta[property='og:title'][content='Share a dua with Osama']", 1
  end

  test "the /welcome address always shows the home page, even when signed in" do
    sign_in users(:osama)
    get welcome_path
    assert_response :success
    assert_select "h1", "Carry their duas with you."
    assert_select "meta[property='og:title'][content='Tawaf Duas']"
  end

  test "About and thank-you pages link to Ko-fi support, not the dua form" do
    get about_path
    assert_select "a[href='https://ko-fi.com/tawafduas']", "Support on Ko-fi"
    assert_select ".support-card .hint", /not a registered charity/
    get share_thanks_path(dua_lists(:umrah).slug)
    assert_select "a[href='https://ko-fi.com/tawafduas']"
    get root_path
    assert_select ".footer-links a.footer-support[href='https://ko-fi.com/tawafduas']"
    get share_path(dua_lists(:umrah).slug)
    assert_select "a[href*='ko-fi.com']", 0
  end

  test "old onrender.com links redirect to the real domain, keeping the page" do
    ENV["CANONICAL_HOST"] = "tawafduas.com"
    host! "tawaf-duas.onrender.com"
    get share_path(dua_lists(:umrah).slug, leave: "note")
    assert_response :moved_permanently
    assert_equal "https://tawafduas.com/d/#{dua_lists(:umrah).slug}?leave=note", response.location
    get "/up"
    assert_response :success
    host! "tawafduas.com"
    get root_path
    assert_response :success
  ensure
    ENV.delete("CANONICAL_HOST")
  end

  test "the duas guide is public, sourced, and linked from tawaf mode" do
    get guide_path
    assert_response :success
    assert_select "h1", "Duas for Umrah, Hajj and Madinah"
    assert_select ".guide-ar[lang=ar][dir=rtl]", minimum: 10
    assert_select ".guide-dua" do |duas|
      duas.each { |d| assert_select d, ".guide-source", 1 }
    end
    assert_select "#tawaf", text: /Yemeni Corner/
    assert_select "#madinah", text: /Rawdah/
    assert_select ".guide-body[data-controller=guide-nav] .guide-jump a[data-guide-nav-target=link]", 7

    sign_in users(:osama)
    get tawaf_dua_list_path(dua_lists(:umrah))
    assert_select ".tawaf-guide-link a[href=?]", guide_path(anchor: "tawaf")
  end

  test "the service worker keeps the guide available offline" do
    get pwa_service_worker_path(format: :js)
    assert_includes response.body, 'c.addAll(["/guide", "/counter"])'
  end
end
