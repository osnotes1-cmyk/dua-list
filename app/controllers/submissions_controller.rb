# Public side: friends and family open the share link and leave a dua.
class SubmissionsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_list
  rate_limit to: 15, within: 10.minutes, only: :create,
             with: -> { redirect_to share_path(params[:slug]), alert: "Too many submissions — please try again in a few minutes." }

  def new
    @dua_request = @dua_list.dua_requests.new
    @note = @dua_list.notes.new
    @mode = params[:leave] == "note" ? "note" : "dua"
  end

  def create
    @dua_request = @dua_list.dua_requests.new(submission_params)
    if @dua_request.save
      redirect_to share_thanks_path(@dua_list.slug, emailed: @dua_request.submitter_email.present?)
    else
      @note = @dua_list.notes.new
      @mode = "dua"
      render :new, status: :unprocessable_entity
    end
  end

  def thanks; end

  private

  def set_list
    @dua_list = DuaList.find_by!(slug: params[:slug])
    @pilgrim  = @dua_list.user
  end

  def submission_params
    params.expect(dua_request: %i[submitter_name submitter_email submitter_phone anonymous body])
  end
end
