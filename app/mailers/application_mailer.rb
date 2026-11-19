class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Dua List <duas@example.com>")
  layout "mailer"
end
