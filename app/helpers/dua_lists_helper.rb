module DuaListsHelper
  def share_message(list)
    "Assalamu alaikum! I'm going for #{list.trip_label}#{" on #{list.trip_date.strftime('%B %-d')}" if list.trip_date} " \
      "insha'Allah. If you'd like me to make a dua for you, leave it here: #{share_url(list.slug)}"
  end

  def whatsapp_share_url(list)
    "https://wa.me/?text=#{ERB::Util.url_encode(share_message(list))}"
  end

  def trip_dates(list)
    return "No trip dates set" unless list.trip_date
    from = list.trip_date.strftime("%B %-d")
    to   = list.return_date&.strftime(list.return_date.month == list.trip_date.month ? "%-d" : "%B %-d")
    to ? "#{from} to #{to}, #{(list.return_date || list.trip_date).year}" : list.trip_date.strftime("%B %-d, %Y")
  end

  def closes_in_words(list)
    return "Trip complete" if list.trip_over?
    return "Open until you close it" if list.closes_at.nil?
    return "Closed #{time_ago_in_words(list.closes_at)} ago" if list.closed?
    "Closes in #{distance_of_time_in_words(Time.current, list.closes_at)}"
  end

  def status_pill(list)
    if list.closed?
      tag.span("Closed", class: "pill pill-grey")
    else
      tag.span("Open", class: "pill")
    end
  end
end
