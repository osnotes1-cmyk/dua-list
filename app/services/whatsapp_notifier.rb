require "net/http"

# Sends a WhatsApp message through Twilio's API.
# Turned off until these environment variables are set:
#   TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_WHATSAPP_FROM (e.g. "+14155238886")
class WhatsappNotifier
  def self.configured?
    %w[TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_WHATSAPP_FROM].all? { ENV[_1].present? }
  end

  def self.deliver(to:, body:)
    return false unless configured?

    sid = ENV["TWILIO_ACCOUNT_SID"]
    uri = URI("https://api.twilio.com/2010-04-01/Accounts/#{sid}/Messages.json")
    req = Net::HTTP::Post.new(uri)
    req.basic_auth(sid, ENV["TWILIO_AUTH_TOKEN"])
    req.set_form_data("From" => "whatsapp:#{ENV['TWILIO_WHATSAPP_FROM']}", "To" => "whatsapp:#{to}", "Body" => body)

    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }
    Rails.logger.warn("[WhatsApp] #{res.code} #{res.body}") unless res.is_a?(Net::HTTPSuccess)
    res.is_a?(Net::HTTPSuccess)
  end
end
