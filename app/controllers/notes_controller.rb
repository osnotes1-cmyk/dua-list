class NotesController < ApplicationController
  allow_unauthenticated_access only: :create
  rate_limit to: 15, within: 10.minutes, only: :create,
             with: -> { redirect_to share_path(params[:slug]), alert: "Too many messages. Try again in a few minutes." }

  # Public: someone leaves a note on the share page
  def create
    @dua_list = DuaList.find_by!(slug: params[:slug])
    @pilgrim  = @dua_list.user
    @note = @dua_list.notes.new(params.expect(note: %i[author_name anonymous body]))
    if @note.save
      redirect_to share_thanks_path(@dua_list.slug, kind: "note")
    else
      @dua_request = @dua_list.dua_requests.new
      @mode = "note"
      render "submissions/new", status: :unprocessable_entity
    end
  end

  # Pilgrim or co-pilgrim removes a note
  def destroy
    list = Current.user.accessible_dua_lists.find_by!(slug: params[:dua_list_id])
    list.notes.find(params[:id]).destroy
    redirect_to dua_list_path(list, filter: "notes"), notice: "Note deleted."
  end
end
