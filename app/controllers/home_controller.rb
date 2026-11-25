# Власний код: головна сторінка (UI-002)
class HomeController < ApplicationController
  def index
    products = Product.visible.with_attached_images.includes(:category, :reviews)
    @new_products = products.order(id: :desc).limit(4)
    @popular_products = products.where(featured: true).limit(4)

    # Обкладинка категорії — фото першого товару з цієї категорії або її підкатегорій
    with_photo = Product.visible.with_attached_images.joins(:images_attachments).distinct
    @category_covers = @nav_categories.to_h do |category|
      [ category.id, with_photo.where(category_id: category.self_and_descendant_ids).first ]
    end
    @banner_product = with_photo.where(featured: true).first
  end
end
