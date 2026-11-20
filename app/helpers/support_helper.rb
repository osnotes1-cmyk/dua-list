module SupportHelper
  # "osama@gmail.com" → "o••••@gmail.com", for confirmation messages
  def masked_email(email)
    local, domain = email.to_s.split("@", 2)
    return email if domain.blank?
    "#{local[0]}#{"•" * [ local.length - 1, 3 ].max}@#{domain}"
  end

  def list_status(list)
    today = Date.current
    if list.duas_purged?
      "Trip over. Duas deleted #{list.duas_purged_at.to_date.strftime("%b %-d, %Y")}"
    elsif list.trip_date && list.return_date && today.between?(list.trip_date, list.return_date)
      "On their trip now"
    elsif list.trip_over?
      "Trip over. Duas will be deleted #{list.purge_on.strftime("%b %-d")}"
    elsif list.open?
      "Open for duas"
    else
      "Closed to new duas"
    end
  end

  def trip_dates(list)
    return "No dates" unless list.trip_date
    [ list.trip_date, list.return_date ].compact.map { |d| d.strftime("%b %-d, %Y") }.join(" – ")
  end
end
