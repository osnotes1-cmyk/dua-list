class DuaMailer < ApplicationMailer
  def completed(dua_request)
    @dua_request = dua_request
    @dua_list    = dua_request.dua_list
    @pilgrim     = dua_request.completed_by || @dua_list.user
    mail to: dua_request.submitter_email,
         subject: "#{@pilgrim.first_name} made your dua during their #{@dua_list.trip_label}"
  end
end
