# Власний код: керування замовленнями (FR-052)
module Admin
  class OrdersController < BaseController
    def index
      @orders = Order.includes(:user).order(created_at: :desc)
      @orders = @orders.where(status: params[:status]) if params[:status].present?
    end

    def show
      @order = Order.includes(order_items: :product).find(params[:id])
    end

    def update
      order = Order.find(params[:id])
      if order.update(params.require(:order).permit(:status, :ttn))
        redirect_to admin_order_path(order), notice: "Замовлення №#{order.id} оновлено: «#{order.status}»"
      else
        redirect_to admin_order_path(order), alert: order.errors.full_messages.join(". ")
      end
    end
  end
end
