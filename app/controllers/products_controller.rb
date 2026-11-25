# Власний код: каталог, пошук, фільтри, сортування, пагінація (FR-020..FR-023)
class ProductsController < ApplicationController
  PER_PAGE = 9

  def index
    scope = Product.visible.with_attached_images.includes(:category, :reviews)

    if params[:category_id].present?
      @category = Category.find(params[:category_id])
      scope = scope.where(category_id: @category.self_and_descendant_ids)
    end

    if params[:q].present?
      scope = scope.where("search_text LIKE ?", "%#{Product.sanitize_sql_like(params[:q].strip.downcase)}%")
    end

    scope = scope.where(brand: params[:brand]) if params[:brand].present?
    scope = scope.where(material: params[:material]) if params[:material].present?
    scope = scope.where(color: params[:color]) if params[:color].present?
    scope = scope.where("price >= ?", params[:min_price].to_d) if params[:min_price].present?
    scope = scope.where("price <= ?", params[:max_price].to_d) if params[:max_price].present?
    scope = scope.where("stock > 0") if params[:in_stock] == "1"

    scope = case params[:sort]
    when "price_asc"  then scope.order(price: :asc)
    when "price_desc" then scope.order(price: :desc)
    when "popular"    then scope.order(featured: :desc, id: :desc)
    else scope.order(id: :desc) # новинки
    end

    @total = scope.count
    @pages = [ (@total / PER_PAGE.to_f).ceil, 1 ].max
    @page = params[:page].to_i.clamp(1, @pages)
    @products = scope.offset((@page - 1) * PER_PAGE).limit(PER_PAGE)

    @brands = Product.visible.where.not(brand: [ nil, "" ]).distinct.order(:brand).pluck(:brand)
    @materials = Product.visible.where.not(material: [ nil, "" ]).distinct.order(:material).pluck(:material)
    @colors = Product.visible.where.not(color: [ nil, "" ]).distinct.order(:color).pluck(:color)
  end

  def show
    @product = Product.visible.with_attached_images.includes(:category).find(params[:id])
    @reviews = @product.reviews.approved.includes(:user).order(created_at: :desc)
    @review = Review.new
    if logged_in?
      @own_review = @product.reviews.find_by(user: current_user)
      @can_review = @own_review.nil? && Review.purchased?(current_user, @product)
    end
  end
end
