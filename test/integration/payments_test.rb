# Власний код: інтеграційні тести онлайн-оплати — від оформлення до підтвердження (FR-080..FR-085)
require "test_helper"

class PaymentsTest < ActionDispatch::IntegrationTest
  # LiqPay із тестовими ключами; запит статусу повертає заздалегідь задану відповідь
  class FakeLiqpay < Liqpay
    attr_accessor :status_response

    def initialize
      super(public_key: "sandbox_pub", private_key: "sandbox_priv", sandbox: true)
    end

    private

    def post_api(_data, _signature)
      status_response.to_json
    end
  end

  def checkout_online
    post add_to_cart_path(products(:sink))
    post orders_path, params: { order: { name: "Ольга", email: "olga@test.ua", phone: "+380931112233",
                                         delivery_method_id: delivery_methods(:pickup).id,
                                         payment_method: Order::ONLINE_PAYMENT } }
    Order.find_by!(email: "olga@test.ua")
  end

  # Тіло callback так, як його надсилає LiqPay
  def callback_params(liqpay, payment, **info)
    data = Base64.strict_encode64({ status: "success", order_id: payment.reference, amount: payment.amount.to_f,
                                    currency: "UAH", payment_id: 987654 }.merge(info).to_json)
    { data: data, signature: liqpay.sign(data) }
  end

  # ---------- Тестовий шлюз (ключів LiqPay немає) ----------

  test "після оформлення з оплатою карткою відкривається сторінка оплати" do
    order = checkout_online
    assert_redirected_to new_order_payment_path(order)
    follow_redirect!
    assert_response :success
    assert_match "Тестовий платіжний шлюз", response.body
    assert_equal 1, order.payments.count
  end

  test "оновлення сторінки оплати не створює зайвих спроб" do
    order = checkout_online
    2.times { get new_order_payment_path(order) }
    assert_equal 1, order.payments.count
  end

  test "успішна оплата через тестовий шлюз" do
    order = checkout_online
    get new_order_payment_path(order)
    post test_payment_path(order.payments.last, outcome: "success")

    assert_redirected_to order_path(order)
    assert order.reload.paid?
    assert_equal "Оплачено", order.status
    follow_redirect!
    assert_match "Оплачено онлайн", response.body
  end

  test "відмова банку: замовлення не оплачене, можна спробувати ще раз" do
    order = checkout_online
    get new_order_payment_path(order)
    post test_payment_path(order.payments.last, outcome: "failure")

    assert_not order.reload.paid?
    follow_redirect!
    assert_match "Попередня спроба оплати не вдалася", response.body

    get new_order_payment_path(order)
    assert_equal 2, order.payments.count, "нова спроба — новий платіж"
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
    post test_payment_path(payment, outcome: "success")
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

  # ---------- LiqPay ----------

  test "з ключами LiqPay сторінка оплати веде на LiqPay з підписаними даними" do
    liqpay = Liqpay.default = FakeLiqpay.new
    order = checkout_online
    follow_redirect!

    assert_select "form[action=?]", Liqpay::CHECKOUT_URL do
      assert_select "input[name=data]"
      assert_select "input[name=signature]"
      assert_select "input[name=authenticity_token]", count: 0
    end
    data = css_select("input[name=data]").first["value"]
    params = liqpay.decode(data)
    assert_equal order.payments.last.reference, params["order_id"]
    assert_equal 1890.0, params["amount"]
    assert_match "/payments/liqpay/callback", params["server_url"]
    assert_equal liqpay.sign(data), css_select("input[name=signature]").first["value"]
  end

  test "callback LiqPay з правильним підписом зараховує оплату" do
    liqpay = Liqpay.default = FakeLiqpay.new
    payment = orders(:online_unpaid).payments.create!(provider: "liqpay", amount: 1890)

    post liqpay_callback_path, params: callback_params(liqpay, payment)
    assert_response :success
    assert payment.reload.success?
    assert_equal "987654", payment.external_id
    assert orders(:online_unpaid).reload.paid?
  end

  test "callback з підробленим підписом відхиляється" do
    Liqpay.default = FakeLiqpay.new
    payment = orders(:online_unpaid).payments.create!(provider: "liqpay", amount: 1890)
    forged = Liqpay.new(public_key: "sandbox_pub", private_key: "вгадав", sandbox: true)

    post liqpay_callback_path, params: callback_params(forged, payment)
    assert_response :bad_request
    assert_not orders(:online_unpaid).reload.paid?
  end

  test "callback з іншою сумою не зараховує оплату" do
    liqpay = Liqpay.default = FakeLiqpay.new
    payment = orders(:online_unpaid).payments.create!(provider: "liqpay", amount: 1890)

    post liqpay_callback_path, params: callback_params(liqpay, payment, amount: 1.0)
    assert payment.reload.failure?
    assert_not orders(:online_unpaid).reload.paid?
  end

  test "callback для невідомого платежу" do
    liqpay = Liqpay.default = FakeLiqpay.new
    payment = Payment.new(reference: "SD-0-NOPE", amount: 10)
    post liqpay_callback_path, params: callback_params(liqpay, payment)
    assert_response :not_found
  end

  test "повернення з LiqPay уточнює статус, навіть якщо callback не дійшов (localhost)" do
    liqpay = Liqpay.default = FakeLiqpay.new
    order = orders(:online_unpaid)
    payment = order.payments.create!(provider: "liqpay", amount: 1890)
    liqpay.status_response = { status: "sandbox", order_id: payment.reference, amount: 1890.0, currency: "UAH", payment_id: 555 }

    get result_order_payment_path(order)
    assert_redirected_to order_path(order)
    assert order.reload.paid?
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
