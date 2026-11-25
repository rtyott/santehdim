# Власний код: інтеграційні тести кошика та оформлення замовлення (UC-05, FR-024..FR-027)
require "test_helper"

class CartAndCheckoutTest < ActionDispatch::IntegrationTest
  # Дані форми оформлення: за замовчуванням — Нова пошта у відділення
  def order_params(**overrides)
    { name: "Іван Петренко", email: "ivan@test.ua", phone: "+380501112233",
      delivery_method_id: delivery_methods(:nova_poshta).id, city: "Київ", warehouse: "Відділення №1",
      payment_method: "При отриманні" }.merge(overrides)
  end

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
      post orders_path, params: { order: order_params }
    end
    order = Order.find_by!(email: "ivan@test.ua")
    assert_redirected_to order_path(order)
    assert_equal 3, products(:mixer).reload.stock          # було 5
    assert_equal 0, order.delivery_cost                    # товарів на 7798 грн ≥ 3000 — доставка безкоштовна
    assert_equal BigDecimal("7798"), order.total
    assert_equal "Нова пошта", order.delivery_name
    assert_equal "Нове", order.status
    assert_empty session[:cart]

    follow_redirect!
    assert_response :success
    assert_match "Замовлення №#{order.id}", response.body
  end

  test "знижка за промокодом зберігається в замовленні" do
    post add_to_cart_path(products(:sink))
    post apply_promo_path, params: { code: "SANTEH10" }
    post orders_path, params: { order: order_params }
    order = Order.find_by!(email: "ivan@test.ua")
    assert_equal BigDecimal("189"), order.discount
    assert_equal 80, order.delivery_cost                   # 1701 < 3000 — доставка платна
    assert_equal BigDecimal("1781"), order.total           # 1890 − 189 + 80
  end

  test "якщо товар закінчився під час оформлення, замовлення не створюється" do
    post add_to_cart_path(products(:sink)), params: { quantity: 2 }
    products(:sink).update_column(:stock, 1) # хтось інший встиг купити

    assert_no_difference "Order.count" do
      post orders_path, params: { order: order_params }
    end
    assert_response :unprocessable_entity
    assert_equal 1, products(:sink).reload.stock
  end

  test "помилки у формі не списують залишок" do
    post add_to_cart_path(products(:mixer))
    assert_no_difference "Order.count" do
      post orders_path, params: { order: order_params(phone: "123") }
    end
    assert_response :unprocessable_entity
    assert_equal 5, products(:mixer).reload.stock
  end

  test "на сторінці оформлення лише увімкнені способи доставки" do
    post add_to_cart_path(products(:sink))
    get new_order_path
    assert_select "input[type=radio][name=?]", "order[delivery_method_id]", 3
    assert_match ERB::Util.html_escape("Кур'єр"), response.body
    assert_no_match "Укрпошта", response.body
  end

  test "самовивіз оформлюється без адреси" do
    post add_to_cart_path(products(:sink))
    post orders_path, params: { order: order_params(delivery_method_id: delivery_methods(:pickup).id, city: "", warehouse: "") }
    order = Order.find_by!(email: "ivan@test.ua")
    assert_equal 0, order.delivery_cost
    assert_equal BigDecimal("1890"), order.total
  end

  test "кур'єр без адреси — помилка у формі" do
    post add_to_cart_path(products(:sink))
    assert_no_difference "Order.count" do
      post orders_path, params: { order: order_params(delivery_method_id: delivery_methods(:courier).id, address: "") }
    end
    assert_response :unprocessable_entity
  end

  test "вимкнений спосіб доставки підставити не можна" do
    post add_to_cart_path(products(:sink))
    assert_no_difference "Order.count" do
      post orders_path, params: { order: order_params(delivery_method_id: delivery_methods(:archived).id, address: "вул. Шевченка, 1") }
    end
    assert_response :unprocessable_entity
  end

  test "кошик підказує, скільки бракує до безкоштовної доставки" do
    post add_to_cart_path(products(:sink)) # 1890 грн
    get cart_path
    assert_match "До безкоштовної доставки", response.body
    assert_match "1 110,00 грн", response.body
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
