# Власний код: оформлення замовлення (UC-05, FR-025..FR-027, FR-070..FR-072, NFR-032)
class OrdersController < ApplicationController
  before_action :require_login, only: :repeat

  def new
    return redirect_to(cart_path, alert: "Кошик порожній") if cart.empty?
    methods = DeliveryMethod.active.ordered
    @order = Order.new(name: current_user&.name, email: current_user&.email, phone: current_user&.phone,
                       delivery_method: methods.find(&:nova_poshta?) || methods.first,
                       payment_method: "При отриманні")
    load_summary
  end

  def create
    items = cart_items
    return redirect_to(cart_path, alert: "Кошик порожній") if items.empty?

    @order = Order.new(order_params.merge(user: current_user, status: "Нове"))
    items.each do |i|
      @order.order_items.build(product: i[:product], quantity: i[:quantity], price: i[:product].price)
    end
    @order.calculate_total(CartController::PROMO_CODES.fetch(session[:promo].to_s, 0))

    saved = false
    # Транзакція: замовлення і списання залишків зберігаються разом або не зберігаються зовсім
    Order.transaction do
      short = items.find { |i| i[:quantity] > i[:product].reload.stock }
      if short
        @order.errors.add(:base, "Товару «#{short[:product].name}» недостатньо. Доступно: #{short[:product].stock} шт.")
        raise ActiveRecord::Rollback
      end
      raise ActiveRecord::Rollback unless @order.save
      items.each { |i| i[:product].decrement!(:stock, i[:quantity]) }
      saved = true
    end

    if saved
      session[:cart] = {}
      session.delete(:promo)
      session[:last_order_id] = @order.id
      OrderMailer.confirmation(@order).deliver_later
      if @order.online_payment?
        redirect_to new_order_payment_path(@order), notice: "Замовлення №#{@order.id} оформлено. Залишилося його оплатити."
      else
        redirect_to order_path(@order), notice: "Замовлення №#{@order.id} успішно оформлено!"
      end
    else
      load_summary
      render :new, status: 422
    end
  end

  def show
    @order = Order.includes(order_items: :product).find(params[:id])
    redirect_to root_path, alert: "Замовлення не знайдено" unless order_accessible?(@order)
  end

  # Повторити замовлення з особистого кабінету (FR-044)
  def repeat
    order = current_user.orders.includes(:order_items).find(params[:id])
    order.order_items.each do |item|
      key = item.product_id.to_s
      cart[key] = cart[key].to_i + item.quantity
    end
    redirect_to cart_path, notice: "Товари із замовлення №#{order.id} додано в кошик"
  end

  private

  def load_summary
    @items = cart_items
    @items_total = @items.sum { |i| i[:subtotal] }
    @discount_percent = CartController::PROMO_CODES.fetch(session[:promo].to_s, 0)
    @goods_total = @items_total - (@items_total * @discount_percent / 100).round(2) # товари зі знижкою
    @delivery_methods = DeliveryMethod.active.ordered
  end

  def order_params
    params.require(:order).permit(:name, :email, :phone, :delivery_method_id, :city, :city_ref,
                                  :warehouse, :warehouse_ref, :address, :payment_method, :comment)
  end
end
