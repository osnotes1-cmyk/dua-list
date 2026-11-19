require "test_helper"

class DuaMailerTest < ActionMailer::TestCase
  test "completed" do
    req = dua_requests(:health)
    mail = DuaMailer.completed(req)
    assert_equal [ "rubina@example.com" ], mail.to
    assert_equal "Osama made your dua during their Umrah", mail.subject
    assert_match "good health", mail.text_part.body.to_s
  end
end
