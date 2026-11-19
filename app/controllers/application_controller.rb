class ApplicationController < ActionController::Base
  include Authentication
  # No browser-version gate: family members on older phones still need to submit duas.

  before_action :redirect_to_canonical_host

  private

  # Old links on the Render address (tawaf-duas.onrender.com) move to the real
  # domain, keeping the same page. Only runs when CANONICAL_HOST is set.
  def redirect_to_canonical_host
    canonical = ENV["CANONICAL_HOST"].presence
    return unless canonical && request.host.end_with?(".onrender.com") && request.path != "/up"

    redirect_to "https://#{canonical}#{request.fullpath}", status: :moved_permanently, allow_other_host: true
  end
end
