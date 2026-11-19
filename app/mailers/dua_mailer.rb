class DuaMailer < ApplicationMailer
  def completed(dua_request)
    @dua_request = dua_request
    @dua_list    = dua_request.dua_list
    @pilgrim     = dua_request.completed_by || @dua_list.user
    mail to: dua_request.submitter_email,
         subject: "#{@pilgrim.first_name} made your dua during their #{@dua_list.trip_label}"
  end

  # A record for the owner's archive (MAIL_BCC) that someone was notified.
  # Deliberately contains no dua text, so nothing outlives the trip's deletion.
  def archive_notice(list_title:, recipient_label:, made_by:, made_at:)
    @list_title, @recipient_label, @made_by, @made_at = list_title, recipient_label, made_by, made_at
    mail to: ENV.fetch("MAIL_BCC"), subject: "Notified: #{recipient_label} (#{list_title})"
  end
end
