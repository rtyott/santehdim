# Власний код: реєстрація (UC-01)
class UsersController < ApplicationController
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params.merge(role: "customer"))
    if @user.save
      session[:user_id] = @user.id
      redirect_to account_path, notice: "Реєстрація успішна. Вітаємо, #{@user.name}!"
    else
      render :new, status: 422
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email, :phone, :password, :password_confirmation)
  end
end
