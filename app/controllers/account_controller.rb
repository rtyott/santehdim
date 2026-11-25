# Власний код: особистий кабінет — історія замовлень, редагування профілю, зміна пароля (FR-044, FR-016, FR-017)
class AccountController < ApplicationController
  before_action :require_login

  def show
    @orders = current_user.orders.includes(order_items: :product).order(created_at: :desc)
    @messages = current_user.contact_messages.recent
  end

  def edit
    @user = current_user
  end

  def update
    @user = current_user
    if @user.update(profile_params)
      redirect_to account_path, notice: "Профіль оновлено"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def edit_password
    @user = current_user
  end

  # Новий пароль приймається лише разом із правильним поточним
  def update_password
    @user = current_user
    unless @user.authenticate(params.dig(:user, :current_password).to_s)
      @user.errors.add(:base, "Поточний пароль введено неправильно")
      return render :edit_password, status: :unprocessable_entity
    end

    new_password = params.dig(:user, :password).to_s
    if new_password.blank?
      @user.errors.add(:password, :blank)
      return render :edit_password, status: :unprocessable_entity
    end

    if @user.update(password: new_password, password_confirmation: params.dig(:user, :password_confirmation).to_s)
      start_session_for(@user) # інші пристрої з цим обліковим записом буде відключено
      redirect_to account_path, notice: "Пароль змінено"
    else
      render :edit_password, status: :unprocessable_entity
    end
  end

  private

  def profile_params
    params.require(:user).permit(:name, :email, :phone)
  end
end
