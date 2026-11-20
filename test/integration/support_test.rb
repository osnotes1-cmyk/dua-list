require "test_helper"

class SupportTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { ENV["ADMIN_EMAILS"] = "osama@example.com" }
  teardown { ENV.delete("ADMIN_EMAILS") }

  test "support lookup is hidden from visitors and other accounts" do
    get support_path(q: "fatima@example.com")
    assert_response :not_found
    sign_in users(:fatima)
    get support_path(q: "osama@example.com")
    assert_response :not_found
    post support_send_reset_path, params: { user_id: users(:osama).id }
    assert_response :not_found
  end

  test "finds an account and its lists without showing anything anyone wrote" do
    list = dua_lists(:umrah)
    list.dua_requests.create!(submitter_name: "Maryam", body: "Please pray my mother recovers")
    list.notes.create!(author_name: "Bilal", body: "Bring a small prayer mat")

    sign_in users(:osama)
    get support_path(q: "  OSAMA@example.com ")
    assert_response :success
    assert_select ".support-name", users(:osama).name
    assert_select ".support-list strong", list.title
    assert_no_match(/mother recovers|prayer mat|Maryam|Bilal/, response.body)
  end

  test "says when nothing matches" do
    sign_in users(:osama)
    get support_path(q: "nobody@example.com")
    assert_select "h2", "No account found"
  end

  test "sends a reset link to the account's own email" do
    sign_in users(:osama)
    assert_enqueued_emails 1 do
      post support_send_reset_path, params: { user_id: users(:fatima).id, q: "fatima@example.com" }
    end
    assert_redirected_to support_path(q: "fatima@example.com")
    follow_redirect!
    assert_match "f•••••@example.com", response.body
  end
end
