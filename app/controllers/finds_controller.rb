# Lets someone without a share link find a pilgrim's list by the pilgrim's
# exact email address or phone number. No name search, so strangers can't browse.
class FindsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 20, within: 10.minutes, only: :show,
             with: -> { redirect_to root_path(anchor: "find"), alert: "Too many searches. Try again in a few minutes." }

  def show
    @query = params[:q].to_s.strip
    return redirect_to(root_path(anchor: "find")) if @query.blank?
    UsageCount.bump!("find_search")

    pilgrims = @query.include?("@") ? User.where(email_address: @query.downcase) : User.with_phone(@query)
    @lists = DuaList.where(user: pilgrims, findable: true)
                    .where("closes_at IS NULL OR closes_at > ?", Time.current)
                    .includes(:user).order(trip_date: :asc)

    redirect_to share_path(@lists.first.slug) if @lists.one?
  end
end
