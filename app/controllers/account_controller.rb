# Власний код: особистий кабінет (FR-044)
class AccountController < ApplicationController
  before_action :require_login

  def show
    @orders = current_user.orders.includes(order_items: :product).order(created_at: :desc)
    @messages = current_user.contact_messages.recent
  end
end
