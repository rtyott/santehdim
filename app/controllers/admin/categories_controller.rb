# Власний код: керування деревом категорій каталогу (FR-055)
module Admin
  class CategoriesController < BaseController
    before_action :set_category, only: [ :edit, :update, :destroy ]

    def index
      @roots = Category.roots.includes(children: :children)
      @product_counts = Product.group(:category_id).count
    end

    def new
      @category = Category.new(parent_id: params[:parent_id], position: 0)
    end

    def create
      @category = Category.new(category_params)
      if @category.save
        redirect_to admin_categories_path, notice: "Категорію «#{@category.name}» створено"
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @category.update(category_params)
        redirect_to admin_categories_path, notice: "Категорію «#{@category.name}» оновлено"
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # Видаляється лише порожня категорія — без товарів і підкатегорій
    def destroy
      if @category.children.exists?
        redirect_to admin_categories_path, alert: "Спершу видаліть або перенесіть підкатегорії «#{@category.name}»"
      elsif @category.products.exists?
        redirect_to admin_categories_path, alert: "У категорії «#{@category.name}» є товари — перенесіть їх в іншу категорію"
      else
        @category.destroy!
        redirect_to admin_categories_path, notice: "Категорію «#{@category.name}» видалено"
      end
    end

    private

    def set_category
      @category = Category.find(params[:id])
    end

    def category_params
      params.require(:category).permit(:name, :parent_id, :position)
    end
  end
end
