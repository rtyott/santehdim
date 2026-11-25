# Власний код: додавання відгуку, який потрапляє на модерацію (FR-042, FR-043)
class ReviewsController < ApplicationController
  before_action :require_login

  def create
    product = Product.visible.find(params[:product_id])
    review = product.reviews.new(review_params.merge(user: current_user, approved: false))
    if review.save
      redirect_to product_path(product, anchor: "tabs"), notice: "Дякуємо! Відгук з'явиться після модерації."
    else
      redirect_to product_path(product, anchor: "tabs"), alert: review.errors.full_messages.join(". ")
    end
  end

  private

  def review_params
    params.require(:review).permit(:rating, :body)
  end
end
