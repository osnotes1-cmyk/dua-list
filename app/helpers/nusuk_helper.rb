# Links out to Nusuk, the Saudi Ministry of Hajj and Umrah's official app,
# where pilgrims book their Umrah permit and Rawdah visit. There's no public
# Nusuk API, so Tawaf Duas only points people to the right store page.
module NusukHelper
  NUSUK_IOS     = "https://apps.apple.com/app/id6469515422".freeze
  NUSUK_ANDROID = "https://play.google.com/store/apps/details?id=com.moh.nusukapp".freeze
  NUSUK_WEB     = "https://www.nusuk.sa".freeze

  # The App Store page on iPhone/iPad (it shows "Open" if Nusuk is installed),
  # Google Play on Android, and the website everywhere else.
  def nusuk_url
    ua = request.user_agent.to_s
    if ua.match?(/iPhone|iPad|iPod/) then NUSUK_IOS
    elsif ua.include?("Android") then NUSUK_ANDROID
    else NUSUK_WEB
    end
  end

  def link_to_nusuk(text = "Open Nusuk", **options)
    link_to text, nusuk_url, target: "_blank", rel: "noopener", **options
  end

  def nusuk_checklist(list)
    setup = [ "setup", "Set up Nusuk", "Make an account and add your visa and passport, plus anyone travelling with you. Do it before you fly, not on arrival." ]
    rawdah = [ "rawdah", "Book your Rawdah visit", "Booked separately from everything else. Slots go quickly, so book as soon as you know your Madinah dates." ]
    if list.trip_type == "hajj"
      [ setup, [ "card", "Find your Nusuk card", "Your Hajj ID. It's in the Nusuk app; keep it easy to reach." ], rawdah ]
    else
      [ setup, [ "permit", "Book your Umrah permit", "A time slot to enter Masjid al-Haram for your Umrah. You'll need it even with an Umrah visa." ], rawdah ]
    end
  end
end
