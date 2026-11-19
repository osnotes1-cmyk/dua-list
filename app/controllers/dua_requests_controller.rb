class DuaRequestsController < ApplicationController
  before_action :set_request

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
