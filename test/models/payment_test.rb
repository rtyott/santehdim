# Власний код: модульні тести моделі Payment і оплати замовлення
require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  setup do
    @order = orders(:online_unpaid)
    @payment = @order.payments.create!(provider: "test", amount: 1890)
  end

  test "кожна спроба оплати отримує унікальний номер" do
    other = @order.payments.create!(provider: "test", amount: 1890)
    assert_match(/\ASD-#{@order.id}-[0-9A-F]{8}\z/, @payment.reference)
    assert_not_equal @payment.reference, other.reference
    assert @payment.pending?
  end

  test "сума оплати має бути більшою за нуль, шлюз — зі списку" do
    assert_not @order.payments.build(provider: "test", amount: 0).valid?
    assert_not @order.payments.build(provider: "paypal", amount: 10).valid?
  end

  test "успішна оплата: платіж успішний, замовлення оплачене і переходить у статус «Оплачено»" do
    @payment.complete!(external_id: "TEST-1")
    assert @payment.reload.success?
    assert_equal "TEST-1", @payment.external_id
    assert @order.reload.paid?
    assert_equal "Оплачено", @order.status
  end

  test "оплата замовлення, яке вже в обробці, не змінює його статус" do
    @order.update!(status: "В обробці")
    @payment.complete!
    assert_equal "В обробці", @order.reload.status
    assert @order.paid?
  end

  test "відмова банку" do
    @payment.fail!
    assert @payment.reload.failure?
    assert_not @order.reload.paid?
    assert @order.payable_online?, "можна спробувати ще раз"
  end
end
