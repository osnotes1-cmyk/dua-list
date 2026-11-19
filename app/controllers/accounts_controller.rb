class AccountsController < ApplicationController
  def edit
    @user = Current.user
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
