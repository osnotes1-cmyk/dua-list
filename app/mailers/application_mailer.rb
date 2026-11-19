class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Tawaf Duas <duas@example.com>")
  layout "mailer"
end
