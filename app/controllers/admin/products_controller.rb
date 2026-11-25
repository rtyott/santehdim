# Власний код: керування товарами і їх фото (FR-050, FR-051)
module Admin
  class ProductsController < BaseController
    before_action :set_product, only: [ :edit, :update, :destroy, :remove_image ]

    def index
      @products = Product.with_attached_images.includes(:category).order(:name)
      if params[:q].present?
        @products = @products.where("search_text LIKE ?", "%#{Product.sanitize_sql_like(params[:q].strip.downcase)}%")
      end
    end

    def new
      @product = Product.new(stock: 0)
    end

    def create
      @product = Product.new(product_params)
      @product.images.attach(new_images) if new_images.any?
      if @product.save
        redirect_to admin_products_path, notice: "Товар «#{@product.name}» створено"
      else
        render :new, status: 422
      end
    end

    def edit
    end

    # Нові фото додаються до наявних, а не замінюють їх
    def update
      @product.assign_attributes(product_params)
      @product.images.attach(new_images) if new_images.any?
      if @product.save
        redirect_to admin_products_path, notice: "Товар «#{@product.name}» оновлено"
      else
        render :edit, status: 422
      end
    end

    # Товари, які є в замовленнях, не видаляються фізично, а приховуються (м'яке видалення)
    def destroy
      if @product.order_items.exists?
        @product.update(hidden: true)
        redirect_to admin_products_path, notice: "Товар є в замовленнях, тому його приховано з вітрини"
      else
        @product.destroy
        redirect_to admin_products_path, notice: "Товар видалено"
      end
    end

    def remove_image
      @product.images.find(params[:image_id]).purge
      redirect_to edit_admin_product_path(@product), notice: "Фото видалено"
    end

    private

    def set_product
      @product = Product.find(params[:id])
    end

    def product_params
      params.require(:product).permit(:name, :sku, :category_id, :brand, :material, :color,
                                      :price, :stock, :description, :featured, :hidden)
    end

    def new_images
      @new_images ||= Array(params.dig(:product, :images)).compact_blank
    end
  end
end
