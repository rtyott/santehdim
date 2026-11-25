# Власний код: кошик у сесії (FR-024, FR-026, FR-045)
class CartController < ApplicationController
  PROMO_CODES = { "SANTEH10" => 10 }.freeze

  def show
    @items = cart_items
    @items_total = @items.sum { |i| i[:subtotal] }
    @discount_percent = PROMO_CODES.fetch(session[:promo].to_s, 0)
    @discount = (@items_total * @discount_percent / 100).round(2)
    @free_delivery = DeliveryMethod.active.where.not(free_from: nil).order(:free_from).first
  end

  def add
    product = Product.visible.find(params[:product_id])
    key = product.id.to_s
    quantity = cart[key].to_i + [ params[:quantity].to_i, 1 ].max

    if quantity > product.stock
      return redirect_back fallback_location: product_path(product),
                           alert: "Недостатньо товару на складі. Доступно: #{product.stock} шт."
    end

    cart[key] = quantity
    redirect_back fallback_location: cart_path, notice: "«#{product.name}» додано в кошик"
  end

  def update
    product = Product.find(params[:product_id])
    quantity = params[:quantity].to_i
    if quantity <= 0
      cart.delete(product.id.to_s)
    elsif quantity > product.stock
      cart[product.id.to_s] = product.stock
      flash[:alert] = "Доступно лише #{product.stock} шт. товару «#{product.name}»"
    else
      cart[product.id.to_s] = quantity
    end
    redirect_to cart_path
  end

  def remove
    cart.delete(params[:product_id].to_s)
    redirect_to cart_path, notice: "Товар видалено з кошика"
  end

  def apply_promo
    code = params[:code].to_s.strip.upcase
    if PROMO_CODES.key?(code)
      session[:promo] = code
      redirect_to cart_path, notice: "Промокод застосовано: знижка #{PROMO_CODES[code]}%"
    else
      session.delete(:promo)
      redirect_to cart_path, alert: "Промокод не знайдено"
    end
  end
end
