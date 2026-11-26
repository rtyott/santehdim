# Власний код: інтеграційні тести онлайн-оплати — від оформлення до підтвердження (FR-080..FR-085)
require "test_helper"

class PaymentsTest < ActionDispatch::IntegrationTest
  def checkout_online
    post add_to_cart_path(products(:sink))
    post orders_path, params: { order: { name: "Ольга", email: "olga@test.ua", phone: "+380931112233",
                                         delivery_method_id: delivery_methods(:pickup).id,
                                         payment_method: Order::ONLINE_PAYMENT } }
    Order.find_by!(email: "olga@test.ua")
  end

  def pay(payment, card_number = "4242 4242 4242 4242", expiry: "12/30", cvv: "123")
    post pay_payment_path(payment), params: { card: { card_number: card_number, expiry: expiry, cvv: cvv } }
  end

  # ---------- Навчальний платіжний шлюз ----------

  test "після оформлення з оплатою карткою відкривається сторінка оплати" do
    order = checkout_online
    assert_redirected_to new_order_payment_path(order)
    follow_redirect!
    assert_response :success
    assert_select "h1", /Оплата замовлення/
    assert_select "input[name=?][data-controller=?]", "card[expiry]", "card-expiry"
    assert_select "input[name=?]", "card[card_number]"
    assert_select "input[name=?]", "card[expiry]"
    assert_select "input[name=?]", "card[cvv]"
    assert_equal 1, order.payments.count
  end

  test "оновлення сторінки оплати не створює зайвих спроб" do
    order = checkout_online
    2.times { get new_order_payment_path(order) }
    assert_equal 1, order.payments.count
  end

  test "успішна оплата карткою" do
    order = checkout_online
    get new_order_payment_path(order)
    pay(order.payments.last)

    assert_redirected_to order_path(order)
    assert order.reload.paid?
    assert_equal "Оплачено", order.status
    payment = order.payments.last
    assert_equal "Visa •••• 4242", payment.payload["card"]
    assert_no_match "4242424242424242", payment.payload.to_json, "повний номер картки не зберігається"
    follow_redirect!
    assert_match "Оплачено онлайн", response.body
  end

  test "відмова банку: замовлення не оплачене, можна спробувати ще раз" do
    order = checkout_online
    get new_order_payment_path(order)
    pay(order.payments.last, CardDetails::DECLINED_NUMBER)

    assert_not order.reload.paid?
    follow_redirect!
    assert_match "Попередня спроба оплати не вдалася", response.body

    get new_order_payment_path(order)
    assert_equal 2, order.payments.count, "нова спроба — новий платіж"
  end

  test "неправильні дані картки: оплата не проводиться, показано помилки" do
    order = checkout_online
    get new_order_payment_path(order)
    pay(order.payments.last, "4242 4242 4242 4241", expiry: "01/20", cvv: "12")

    assert_response :unprocessable_entity
    assert_match "Номер картки введено неправильно", response.body
    assert_match "Термін дії картки минув", response.body
    assert_match "CVV", response.body
    assert order.payments.last.reload.pending?
    assert_not order.reload.paid?
  end

  test "чуже замовлення оплатити не можна" do
    sign_in_as users(:newcomer)
    get new_order_payment_path(orders(:online_unpaid))
    assert_redirected_to order_path(orders(:online_unpaid))
    assert_empty orders(:online_unpaid).payments
  end

  test "чужий тестовий платіж підтвердити не можна" do
    payment = orders(:online_unpaid).payments.create!(provider: "test", amount: 1890)
    sign_in_as users(:newcomer)
    pay(payment)
    assert_redirected_to root_path
    assert_not orders(:online_unpaid).reload.paid?
  end

  test "оплачене замовлення повторно не оплачується" do
    orders(:online_unpaid).mark_paid!
    sign_in_as users(:buyer)
    get new_order_payment_path(orders(:online_unpaid))
    assert_redirected_to order_path(orders(:online_unpaid))
  end

  test "покупець бачить кнопку «Оплатити» в кабінеті" do
    sign_in_as users(:buyer)
    get account_path
    assert_select "a[href=?]", new_order_payment_path(orders(:online_unpaid))
  end

  test "без платіжного шлюзу онлайн-оплата не пропонується" do
    PaymentGateway.test_mode = false
    post add_to_cart_path(products(:sink))
    get new_order_path
    assert_select "input[value=?]", Order::ONLINE_PAYMENT, count: 0
  end

  # ---------- Скасування ----------

  test "менеджер скасовує замовлення — товари повертаються на склад" do
    sign_in_as users(:manager)
    assert_difference -> { products(:sink).reload.stock }, 1 do
      patch admin_order_path(orders(:online_unpaid)), params: { order: { status: "Скасовано" } }
    end
    patch admin_order_path(orders(:online_unpaid)), params: { order: { status: "Нове" } }
    assert_match "не можна відновити", flash[:alert]
  end

  test "менеджер бачить спроби оплати в замовленні" do
    orders(:online_unpaid).payments.create!(provider: "test", amount: 1890).complete!(external_id: "TEST-1")
    sign_in_as users(:manager)
    get admin_order_path(orders(:online_unpaid))
    assert_match "Спроби оплати", response.body
    assert_match "TEST-1", response.body
  end
end
