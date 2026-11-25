# Власний код: керування способами доставки — вартість, безкоштовна доставка від суми, порядок (FR-070, FR-071)
module Admin
  class DeliveryMethodsController < BaseController
    before_action :set_delivery_method, only: [ :edit, :update, :destroy ]

    def index
      @delivery_methods = DeliveryMethod.ordered
      @orders_count = Order.group(:delivery_method_id).count
    end

    def new
      @delivery_method = DeliveryMethod.new(kind: "courier", position: DeliveryMethod.maximum(:position).to_i + 1)
    end

    def create
      @delivery_method = DeliveryMethod.new(delivery_method_params)
      if @delivery_method.save
        redirect_to admin_delivery_methods_path, notice: "Спосіб доставки «#{@delivery_method.name}» створено"
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @delivery_method.update(delivery_method_params)
        redirect_to admin_delivery_methods_path, notice: "Спосіб доставки «#{@delivery_method.name}» оновлено"
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # Спосіб, яким уже доставляли замовлення, не видаляється, а вимикається
    def destroy
      if @delivery_method.orders.exists?
        @delivery_method.update!(active: false)
        redirect_to admin_delivery_methods_path, notice: "«#{@delivery_method.name}» є в замовленнях, тому його вимкнено"
      else
        @delivery_method.destroy!
        redirect_to admin_delivery_methods_path, notice: "Спосіб доставки видалено"
      end
    end

    private

    def set_delivery_method
      @delivery_method = DeliveryMethod.find(params[:id])
    end

    def delivery_method_params
      params.require(:delivery_method).permit(:name, :kind, :price, :free_from, :description, :position, :active)
    end
  end
end
