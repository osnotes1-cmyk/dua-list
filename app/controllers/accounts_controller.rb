class AccountsController < ApplicationController
  def edit
    @user = Current.user
  end

  # Permanently deletes the account and everything in it: lists, duas, notes, journal.
  def destroy
    user = Current.user
    terminate_session
    user.destroy
    redirect_to root_path, notice: "Your account and everything in it have been deleted."
  end

  def update
    @user = Current.user
    if @user.update(params.expect(user: %i[name phone]))
      redirect_to dua_lists_path, notice: "Account saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end
end
