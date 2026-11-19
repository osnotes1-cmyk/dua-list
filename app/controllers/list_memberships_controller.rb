# Lets the list creator add co-pilgrims (e.g. a spouse or travel group)
# who can also see the duas and mark them as made.
class ListMembershipsController < ApplicationController
  before_action :set_list

  def create
    user = User.find_by(email_address: params[:email_address].to_s.strip.downcase)
    if user.nil?
      redirect_to @dua_list, alert: "No account with that email yet. Ask them to sign up at #{new_registration_url}, then add them again."
    else
      membership = @dua_list.list_memberships.new(user:)
      if membership.save
        redirect_to @dua_list, notice: "#{user.first_name} can now see and complete duas on this list."
      else
        redirect_to @dua_list, alert: membership.errors.full_messages.to_sentence
      end
    end
  end

  def destroy
    @dua_list.list_memberships.find(params[:id]).destroy
    redirect_to @dua_list, notice: "Co-pilgrim removed."
  end

  private

  def set_list
    @dua_list = Current.user.dua_lists.find_by!(slug: params[:dua_list_id])
  end
end
