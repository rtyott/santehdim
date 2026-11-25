# Власний код: головна сторінка адмін-панелі з базовою аналітикою (FR-054)
module Admin
  class DashboardController < BaseController
    def index
      active = Order.where.not(status: "Скасовано")
      @orders_count = Order.count
      @new_orders = Order.where(status: "Нове").count
      @revenue = active.sum(:total)
      @products_count = Product.count
      @users_count = User.count
      @pending_reviews = Review.pending.count
      @new_messages = ContactMessage.unanswered.count
      @low_stock = Product.where("stock < 3").order(:stock).limit(5)
      sold = OrderItem.joins(:order).where.not(orders: { status: "Скасовано" })
                      .group(:product_id).sum(:quantity)
      top_ids = sold.sort_by { |_, qty| -qty }.first(5)
      products = Product.where(id: top_ids.map(&:first)).index_by(&:id)
      @top_products = top_ids.filter_map { |id, qty| [ products[id], qty ] if products[id] }
    end
  end
end
