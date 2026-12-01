class PagesController < ApplicationController
  allow_unauthenticated_access

  def home
    redirect_to dua_lists_path if authenticated? && request.path != welcome_path
  end

  def about; end
  def guide; end
  def counter; end
  def terms; end
  def privacy; end
end
