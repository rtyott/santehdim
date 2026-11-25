# Власний код: статичні сторінки (UI-003)
class PagesController < ApplicationController
  def delivery
    @delivery_methods = DeliveryMethod.active.ordered
  end

  def privacy
  end
end
