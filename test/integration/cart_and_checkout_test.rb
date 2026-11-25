# Власний код: інтеграційні тести кошика та оформлення замовлення (UC-05, FR-024..FR-027)
require "test_helper"

class CartAndCheckoutTest < ActionDispatch::IntegrationTest
  ORDER_PARAMS = { name: "Іван Петренко", email: "ivan@test.ua", phone: "+380501112233",
                   delivery_method: "Нова пошта", payment_method: "При отриманні",
                   address: "Київ, відділення №1" }.freeze

  test "товар додається в кошик і показується в ньому" do
    post add_to_cart_path(products(:mixer)), params: { quantity: 2 }
    assert_equal 2, session[:cart][products(:mixer).id.to_s]
    get cart_path
    assert_response :success
    assert_match products(:mixer).name, response.body
  end

  test "не можна додати більше, ніж є на складі" do
    post add_to_cart_path(products(:sink)), params: { quantity: 3 } # на складі 2
    assert_match "Недостатньо товару", flash[:alert]
    assert_nil session[:cart][products(:sink).id.to_s]
  end

  test "прихований товар не можна додати в кошик" do
    post add_to_cart_path(products(:hidden_product))
    assert_response :not_found
  end

  test "кількість 0 видаляє товар з кошика" do
    post add_to_cart_path(products(:mixer))
    patch update_cart_item_path(products(:mixer)), params: { quantity: 0 }
    assert_empty session[:cart]
  end

  test "промокод SANTEH10 застосовується, невідомий — ні" do
    post apply_promo_path, params: { code: " santeh10 " }
    assert_equal "SANTEH10", session[:promo]
    post apply_promo_path, params: { code: "FAKE" }
    assert_nil session[:promo]
  end

  test "оформлення з порожнім кошиком неможливе" do
    get new_order_path
    assert_redirected_to cart_path
  end

  test "гість оформлює замовлення: залишок списується, кошик очищується" do
    post add_to_cart_path(products(:mixer)), params: { quantity: 2 }
    get new_order_path
    assert_response :success

    assert_difference "Order.count", 1 do
      post orders_path, params: { order: ORDER_PARAMS }
    end
    order = Order.find_by!(email: "ivan@test.ua")
    assert_redirected_to order_path(order)
    assert_equal 3, products(:mixer).reload.stock          # було 5
    assert_equal BigDecimal("7878"), order.total           # 2 × 3899 + 80
    assert_equal "Нове", order.status
    assert_empty session[:cart]

    follow_redirect!
    assert_response :success
    assert_match "Замовлення №#{order.id}", response.body
  end

  test "знижка за промокодом зберігається в замовленні" do
    post add_to_cart_path(products(:sink))
    post apply_promo_path, params: { code: "SANTEH10" }
    post orders_path, params: { order: ORDER_PARAMS }
    order = Order.find_by!(email: "ivan@test.ua")
    assert_equal BigDecimal("189"), order.discount
    assert_equal BigDecimal("1781"), order.total           # 1890 − 189 + 80
  end

  test "якщо товар закінчився під час оформлення, замовлення не створюється" do
    post add_to_cart_path(products(:sink)), params: { quantity: 2 }
    products(:sink).update_column(:stock, 1) # хтось інший встиг купити

    assert_no_difference "Order.count" do
      post orders_path, params: { order: ORDER_PARAMS }
    end
    assert_response :unprocessable_entity
    assert_equal 1, products(:sink).reload.stock
  end

  test "помилки у формі не списують залишок" do
    post add_to_cart_path(products(:mixer))
    assert_no_difference "Order.count" do
      post orders_path, params: { order: ORDER_PARAMS.merge(phone: "123") }
    end
    assert_response :unprocessable_entity
    assert_equal 5, products(:mixer).reload.stock
  end

  test "чуже замовлення переглянути не можна" do
    sign_in_as users(:newcomer)
    get order_path(orders(:buyer_order))
    assert_redirected_to root_path
  end

  test "покупець повторює своє замовлення з кабінету" do
    sign_in_as users(:buyer)
    post repeat_order_path(orders(:buyer_order))
    assert_redirected_to cart_path
    assert_equal 1, session[:cart][products(:mixer).id.to_s]
  end
end
