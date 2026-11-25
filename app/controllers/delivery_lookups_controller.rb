# Власний код: JSON-підказки міст і відділень «Нової пошти» для форми оформлення (FR-072)
class DeliveryLookupsController < ApplicationController
  skip_before_action :load_nav_categories # категорії меню для JSON не потрібні
  rate_limit to: 60, within: 1.minute, with: -> { render json: [], status: :too_many_requests }

  def cities
    render json: NovaPoshta.client.cities(params[:q])
  end

  def warehouses
    render json: NovaPoshta.client.warehouses(params[:city_ref], params[:q])
  end
end
