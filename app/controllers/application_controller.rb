# Файл згенеровано `rails new`; вміст класу написано власноруч
class ApplicationController < ActionController::Base
  before_action :load_nav_categories

  helper_method :current_user, :logged_in?, :staff?, :admin?, :cart, :cart_count, :favorite_ids, :order_accessible?

  private

  def load_nav_categories
    @nav_categories = Category.roots.includes(children: :children)
  end

  def current_user
    return nil unless session[:user_id]
    @current_user ||= User.find_by(id: session[:user_id], blocked: false) # заблокований втрачає доступ одразу
  end

  def logged_in?
    current_user.present?
  end

  def staff?
    current_user&.staff? || false
  end

  def admin?
    current_user&.admin? || false
  end

  # Кошик у сесії: { "id_товару" => кількість } (FR-024)
  def cart
    session[:cart] ||= {}
  end

  def cart_count
    cart.values.sum(&:to_i)
  end

  def favorite_ids
    session[:favorites] ||= []
  end

  def cart_items
    products = Product.where(id: cart.keys).with_attached_images.includes(:category).index_by { |p| p.id.to_s }
    cart.filter_map do |id, qty|
      product = products[id.to_s]
      next unless product
      { product: product, quantity: qty.to_i, subtotal: product.price * qty.to_i }
    end
  end

  # Замовлення бачить його власник, персонал або гість, який щойно його оформив
  def order_accessible?(order)
    session[:last_order_id] == order.id || (logged_in? && (order.user_id == current_user.id || staff?))
  end

  def require_login
    return if logged_in?
    redirect_to login_path, alert: "Увійдіть, щоб продовжити"
  end
end
