class PagesController < ApplicationController
  allow_unauthenticated_access

  def home
    redirect_to dua_lists_path if authenticated?
  end

  def about; end
  def terms; end
  def privacy; end
end
