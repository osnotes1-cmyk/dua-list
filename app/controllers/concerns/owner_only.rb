# For pages only the site owner may open (stats, support lookup).
# Owners are listed by email in ADMIN_EMAILS. Anyone else, signed in or not,
# gets a plain 404 so these pages don't reveal that they exist.
module OwnerOnly
  extend ActiveSupport::Concern

  included do
    allow_unauthenticated_access
    before_action :require_owner
  end

  private

  def require_owner
    owners = ENV["ADMIN_EMAILS"].to_s.split(",").map { |e| e.strip.downcase }.reject(&:empty?)
    email = authenticated? && Current.session.user.email_address
    raise ActionController::RoutingError, "Not Found" unless email && owners.include?(email)
  end
end
