class DuaRequestsController < ApplicationController
  before_action :set_request, except: :create

  # The pilgrim (or a co-pilgrim) adds people who asked to be prayed for in person
  def create
    list = Current.user.accessible_dua_lists.find_by!(slug: params[:dua_list_id])
    return redirect_to(dua_list_path(list), alert: "This trip is over, so its duas have been deleted.") if list.duas_purged?

    added = DuaRequest.add_names!(list, params[:names])
    notice = added.empty? ? "Type at least one name." : "Added #{added.map(&:submitter_name).to_sentence}."
    redirect_to dua_list_path(list), notice:
  rescue ActiveRecord::RecordInvalid => e
    redirect_to dua_list_path(list), alert: "Couldn't add those: #{e.record.errors.full_messages.to_sentence}"
  end

  def complete
    @dua_request.complete!(by: Current.user)
    respond
  end

  def undo
    @dua_request.reopen!
    respond
  end

  def hide
    @dua_request.hidden!
    respond(notice: "Hidden from your queue.")
  end

  def destroy
    @dua_request.destroy
    respond(notice: "Dua deleted.")
  end

  private

  def set_request
    list = Current.user.accessible_dua_lists.find_by!(slug: params[:dua_list_id])
    @dua_request = list.dua_requests.find(params[:id])
  end

  def respond(notice: nil)
    respond_to do |format|
      format.html { redirect_back_or_to dua_list_path(@dua_request.dua_list), notice: }
      format.json { render json: { id: @dua_request.id, status: @dua_request.status } }
    end
  end
end
