class ContactMailer < ApplicationMailer
  default bcc: nil

  def message_received(name:, email:, topic:, message:)
    @name, @email, @topic, @message = name, email, topic, message
    mail to: ENV.fetch("CONTACT_TO") { ENV.fetch("SMTP_USERNAME", "owner@example.com") },
         reply_to: email,
         subject: "[Tawaf Duas] #{topic}#{" from #{name}" if name.present?}"
  end
end
