# Власний код: модульні тести моделі Payment і оплати замовлення
require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  setup do
    @order = orders(:online_unpaid)
    @payment = @order.payments.create!(provider: "liqpay", amount: 1890)
  end

  def liqpay_info(**overrides)
    { "status" => "success", "order_id" => @payment.reference, "amount" => 1890.0,
      "currency" => "UAH", "payment_id" => 123456789 }.merge(overrides.transform_keys(&:to_s))
  end

  test "кожна спроба оплати отримує унікальний номер" do
    other = @order.payments.create!(provider: "liqpay", amount: 1890)
    assert_match(/\ASD-#{@order.id}-[0-9A-F]{8}\z/, @payment.reference)
    assert_not_equal @payment.reference, other.reference
    assert @payment.pending?
  end

  test "сума оплати має бути більшою за нуль, система — зі списку" do
    assert_not @order.payments.build(provider: "liqpay", amount: 0).valid?
    assert_not @order.payments.build(provider: "paypal", amount: 10).valid?
  end

  test "успішна оплата: платіж успішний, замовлення оплачене і переходить у статус «Оплачено»" do
    @payment.apply_liqpay!(liqpay_info)
    assert @payment.reload.success?
    assert_equal "123456789", @payment.external_id
    assert @order.reload.paid?
    assert_equal "Оплачено", @order.status
  end

  test "у тестовому режимі LiqPay успішна оплата має статус sandbox" do
    @payment.apply_liqpay!(liqpay_info(status: "sandbox"))
    assert @order.reload.paid?
  end

  test "оплата замовлення, яке вже в обробці, не змінює його статус" do
    @order.update!(status: "В обробці")
    @payment.complete!
    assert_equal "В обробці", @order.reload.status
    assert @order.paid?
  end

  test "якщо сума не збігається, оплата не зараховується" do
    @payment.apply_liqpay!(liqpay_info(amount: 1.0))
    assert @payment.reload.failure?
    assert_not @order.reload.paid?
  end

  test "відмова банку" do
    @payment.apply_liqpay!(liqpay_info(status: "failure"))
    assert @payment.reload.failure?
    assert_not @order.reload.paid?
    assert @order.payable_online?, "можна спробувати ще раз"
  end

  test "оплата в процесі лишає платіж в очікуванні" do
    @payment.apply_liqpay!(liqpay_info(status: "processing"))
    assert @payment.reload.pending?
  end

  test "повторний callback нічого не змінює" do
    @payment.apply_liqpay!(liqpay_info)
    paid_at = @order.reload.paid_at
    travel 1.minute do
      @payment.apply_liqpay!(liqpay_info)
    end
    assert_equal paid_at, @order.reload.paid_at
  end

  test "повернення коштів знімає позначку оплати" do
    @payment.apply_liqpay!(liqpay_info)
    @payment.apply_liqpay!(liqpay_info(status: "reversed"))
    assert @payment.reload.reversed?
    assert_not @order.reload.paid?
  end
end
