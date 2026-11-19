class DuaListsController < ApplicationController
  before_action :set_dua_list, except: %i[index new create]
  before_action :require_owner, only: %i[edit update destroy close reopen]

  def index
    @dua_lists = Current.user.accessible_dua_lists.includes(:user).newest_first
  end

  def show
    @filter   = params[:filter].presence_in(%w[pending completed hidden notes]) || "pending"
    @requests = @filter == "notes" ? DuaRequest.none : @dua_list.dua_requests.where(status: @filter).oldest_first
    @notes    = @dua_list.notes.newest_first if @filter == "notes"
    @progress = @dua_list.progress
    @counts   = @dua_list.dua_requests.group(:status).count
  end

  def new
    @dua_list = Current.user.dua_lists.new(trip_type: "umrah", max_per_person: 3)
  end

  def create
    @dua_list = Current.user.dua_lists.new(dua_list_params)
    if @dua_list.save
      redirect_to @dua_list, notice: "Your list is ready. Share the link below."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @dua_list.update(dua_list_params)
      redirect_to @dua_list, notice: "List updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @dua_list.destroy
    redirect_to dua_lists_path, notice: "List deleted."
  end

  def close
    @dua_list.update!(closes_at: Time.current)
    redirect_to @dua_list, notice: "List closed. No new duas can be submitted."
  end

  def reopen
    @dua_list.update!(closes_at: nil)
    redirect_to @dua_list, notice: "List reopened."
  end

  # Focus mode: one dua at a time, big text, works offline once loaded.
  def tawaf
    @requests = @dua_list.dua_requests.pending.oldest_first
  end

  private

  def set_dua_list
    @dua_list = Current.user.accessible_dua_lists.find_by!(slug: params[:id])
  end

  def require_owner
    redirect_to @dua_list, alert: "Only the list's creator can do that." unless @dua_list.owned_by?(Current.user)
  end

  def dua_list_params
    params.expect(dua_list: %i[title trip_type trip_date return_date closes_at max_per_person message story findable])
  end
end
