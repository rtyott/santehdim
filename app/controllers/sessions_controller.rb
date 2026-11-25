# Власний код: вхід і вихід (UC-02, FR-010, FR-013, FR-015)
class SessionsController < ApplicationController
  # Захист від підбору пароля: не більше 10 спроб входу з однієї IP-адреси за 3 хвилини (NFR-003)
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to login_path, alert: "Забагато спроб входу. Зачекайте кілька хвилин." }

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
      start_session_for(user)
      redirect_to(user.staff? ? admin_root_path : account_path, notice: "Вітаємо, #{user.name}!")
    else
      flash.now[:alert] = "Невірний email або пароль"
      render :new, status: 422
    end
  end

  def destroy
    session.delete(:user_id)
    session.delete(:password_fingerprint)
    redirect_to root_path, notice: "Ви вийшли з облікового запису"
  end
end
