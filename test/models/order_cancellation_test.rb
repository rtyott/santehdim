# Власний код: скасування замовлення повертає товари на склад (FR-085)
require "test_helper"

class OrderCancellationTest < ActiveSupport::TestCase
  test "скасування повертає товари на склад" do
    assert_difference -> { products(:sink).reload.stock }, 1 do
      orders(:online_unpaid).update!(status: "Скасовано")
    end
  end

  test "інші зміни статусу залишків не змінюють" do
    assert_no_difference -> { products(:sink).reload.stock } do
      orders(:online_unpaid).update!(status: "В обробці")
    end
  end

  test "скасоване замовлення не можна відновити" do
    order = orders(:online_unpaid)
    order.update!(status: "Скасовано")
    assert_not order.update(status: "Нове")
    assert order.errors[:status].any?
  end

  test "скасоване замовлення не можна оплатити онлайн" do
    order = orders(:online_unpaid)
    assert order.payable_online?
    order.update!(status: "Скасовано")
    assert_not order.payable_online?
  end

  test "без жодного платіжного шлюзу онлайн-оплату обрати не можна" do
    PaymentGateway.test_mode = false
    order = Order.new(name: "Іван", email: "i@test.ua", phone: "+380501112233", delivery_method: delivery_methods(:pickup),
                      payment_method: Order::ONLINE_PAYMENT)
    assert_not order.valid?
    assert order.errors[:payment_method].any?
  end
end
