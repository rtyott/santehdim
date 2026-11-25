# Власний код: вхід і вихід (UC-02, FR-010, FR-013, FR-015)
class SessionsController < ApplicationController
  def new
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)
    if user&.blocked? && user.authenticate(params[:password])
      flash.now[:alert] = "Обліковий запис заблоковано. Зверніться до адміністратора магазину."
      render :new, status: 422
    elsif user&.authenticate(params[:password])
      saved_cart = cart.dup
      saved_favorites = favorite_ids.dup
      reset_session # нова сесія після входу (захист від фіксації сесії)
      session[:cart] = saved_cart          # кошик гостя переноситься в обліковий запис
      session[:favorites] = saved_favorites
      session[:user_id] = user.id
      redirect_to(user.staff? ? admin_root_path : account_path, notice: "Вітаємо, #{user.name}!")
    else
      flash.now[:alert] = "Невірний email або пароль"
      render :new, status: 422
    end
  end

  def destroy
    session.delete(:user_id)
    redirect_to root_path, notice: "Ви вийшли з облікового запису"
  end
end
