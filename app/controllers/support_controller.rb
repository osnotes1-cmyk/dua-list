# Owner-only account lookup for helping someone who's lost access.
# Shows that an account exists and the state of its lists, as counts only.
# Never shows dua, note or journal text, never signs in as anyone, and never
# changes an account. The one action sends a password reset link to the
# account's own email address.
class SupportController < ApplicationController
  include OwnerOnly

  def show
    @query = params[:q].to_s.strip
    return if @query.blank?

    @users = if @query.include?("@")
      User.where(email_address: @query.downcase)
    else
      User.with_phone(@query)
    end.includes(:dua_lists, :shared_dua_lists).to_a

    Rails.logger.info("[support] lookup: #{@users.size} account(s) found")
  end

  def send_reset
    user = User.find(params[:user_id])
    PasswordsMailer.reset(user).deliver_later
    Rails.logger.info("[support] reset link sent for user #{user.id}")
    redirect_to support_path(q: params[:q]), notice: "Password reset link sent to #{helpers.masked_email(user.email_address)}. It works for 15 minutes."
  end
end
