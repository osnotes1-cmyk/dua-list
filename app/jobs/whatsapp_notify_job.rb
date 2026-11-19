class WhatsappNotifyJob < ApplicationJob
  queue_as :default

  def perform(dua_request)
    pilgrim = dua_request.completed_by || dua_request.dua_list.user
    WhatsappNotifier.deliver(
      to: dua_request.submitter_phone,
      body: "Assalamu alaikum! #{pilgrim.first_name} just made your dua during their #{dua_request.dua_list.trip_label}. 🤲"
    )
  end
end
