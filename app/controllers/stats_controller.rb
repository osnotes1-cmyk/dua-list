# Owner-only usage numbers. Shows counts, never people or dua text.
# Anyone who isn't listed in ADMIN_EMAILS gets a plain 404, so the page
# doesn't reveal that it exists.
class StatsController < ApplicationController
  allow_unauthenticated_access
  before_action :require_owner

  WEEKLY_EVENTS = %w[list_created dua_received dua_made note_received account_created].freeze

  def show
    @all_time  = UsageCount.totals
    @last_7    = UsageCount.totals(since: 6.days.ago.to_date)
    @prior_7   = UsageCount.where(day: 13.days.ago.to_date..7.days.ago.to_date).group(:event).sum(:count).tap { |h| h.default = 0 }

    today = Date.current
    @now = {
      "Accounts"             => User.count,
      "Lists"                => DuaList.count,
      "Open for duas now"    => DuaList.select(&:open?).size,
      "On their trip now"    => DuaList.where(trip_date: ..today, return_date: today..).count,
      "Umrah lists"          => DuaList.where(trip_type: "umrah").count,
      "Hajj lists"           => DuaList.where(trip_type: "hajj").count,
      "Duas waiting to be made" => DuaRequest.pending.count
    }

    weeks = 12
    start = today.beginning_of_week - (weeks - 1).weeks
    rows = UsageCount.where(day: start.., event: WEEKLY_EVENTS).pluck(:day, :event, :count)
    @weeks = (0...weeks).map { |i| start + i.weeks }.reverse
    @weekly = Hash.new { |h, k| h[k] = Hash.new(0) }
    rows.each { |day, event, count| @weekly[day.beginning_of_week][event] += count }
  end

  private

  def require_owner
    owners = ENV["ADMIN_EMAILS"].to_s.split(",").map { |e| e.strip.downcase }.reject(&:empty?)
    email = authenticated? && Current.session.user.email_address
    raise ActionController::RoutingError, "Not Found" unless email && owners.include?(email)
  end
end
