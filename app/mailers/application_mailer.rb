class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Tawaf Duas <duas@example.com>")
  # Optional archive copy of every email (e.g. a Gmail "+tawafduas" address filtered into a label)
  default bcc: ENV["MAIL_BCC"] if ENV["MAIL_BCC"].present?
  layout "mailer"
end
