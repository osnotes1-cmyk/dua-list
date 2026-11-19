class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Tawaf Duas <duas@example.com>")
  # Replies go to the Tawaf Duas inbox, not the sending account
  default reply_to: ENV["MAIL_REPLY_TO"] if ENV["MAIL_REPLY_TO"].present?
  layout "mailer"
end
