# Власний код: обране (FR-040)
class FavoritesController < ApplicationController
  def index
    @products = Product.visible.with_attached_images.includes(:category, :reviews).where(id: favorite_ids)
  end

  def toggle
    product = Product.visible.find(params[:product_id])
    if favorite_ids.include?(product.id)
      favorite_ids.delete(product.id)
      flash[:notice] = "Товар прибрано з обраного"
    else
      favorite_ids << product.id
      flash[:notice] = "Товар додано в обране"
    end
    redirect_back fallback_location: favorites_path
  end
end
