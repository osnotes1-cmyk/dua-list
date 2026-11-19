require "test_helper"

class DuaRequestTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  def new_request(**attrs)
    dua_lists(:umrah).dua_requests.new({ submitter_name: "Bilal", body: "Ya Allah, ease my exams." }.merge(attrs))
  end

  test "valid with a name and body" do
    assert new_request.valid?
  end

  test "anonymous does not need a name" do
    assert new_request(submitter_name: nil, anonymous: true).valid?
    assert_equal "Anonymous", new_request(anonymous: true).display_name
  end

  test "rejects more than the word limit" do
    req = new_request(body: ([ "word" ] * 151).join(" "))
    assert_not req.valid?
    assert_includes req.errors[:body].join, "150 words"
  end

  test "can't submit to a closed list" do
    req = dua_lists(:closed).dua_requests.new(submitter_name: "Bilal", body: "Dua")
    assert_not req.valid?
    assert_includes req.errors[:base].join, "closed"
  end

  test "enforces the per-person limit by email" do
    new_request(submitter_email: "Rubina@Example.com ").save! # 2nd from rubina, limit is 2
    req = new_request(submitter_email: "rubina@example.com")
    assert_not req.valid?
    assert_includes req.errors[:base].join, "limit of 2"
  end

  test "completing emails the submitter and records who made it" do
    req = dua_requests(:health)
    assert_enqueued_emails 1 do
      req.complete!(by: users(:fatima))
    end
    assert req.completed?
    assert_equal users(:fatima), req.completed_by
    assert_not_nil req.completed_at
  end

  test "completing without an email sends nothing" do
    assert_no_enqueued_emails { dua_requests(:anon).complete! }
  end

  test "reopen clears completion" do
    req = dua_requests(:health)
    req.complete!
    req.reopen!
    assert req.pending?
    assert_nil req.completed_at
  end

  test "normalizes phone numbers" do
    assert_equal "+13125550100", new_request(submitter_phone: "+1 (312) 555-0100").submitter_phone
  end

  test "archive copy, when configured, never contains the dua text" do
    ENV["MAIL_BCC"] = "archive@example.com"
    req = dua_requests(:health)
    assert_enqueued_emails 2 do
      req.complete!(by: users(:osama))
    end
    mail = DuaMailer.archive_notice(list_title: "Umrah", recipient_label: "Aunty Rubina", made_by: "Osama", made_at: "now")
    assert_equal [ "archive@example.com" ], mail.to
    assert_no_match(/good health/, mail.body.to_s)
    assert_nil DuaMailer.completed(req).bcc
  ensure
    ENV.delete("MAIL_BCC")
  end
end
