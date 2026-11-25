# Власний код: модульні тести моделі Order (сума замовлення, доставка, валідації)
require "test_helper"

class OrderTest < ActiveSupport::TestCase
  def build_order(**attrs)
    order = Order.new({ name: "Іван", email: "ivan@test.ua", phone: "+380501112233",
                        delivery_method: "Нова пошта", payment_method: "При отриманні",
                        address: "Київ, відділення №1" }.merge(attrs))
    order.order_items.build(product: products(:mixer), quantity: 2, price: 3899)
    order.order_items.build(product: products(:sink), quantity: 1, price: 1890)
    order
  end

  test "сума без знижки: товари + доставка" do
    order = build_order
    order.calculate_total
    assert_equal 9688, order.items_total            # 2 × 3899 + 1890
    assert_equal 0, order.discount
    assert_equal 9768, order.total                  # + 80 грн Нова пошта
  end

  test "знижка за промокодом рахується лише від вартості товарів" do
    order = build_order(delivery_method: "Кур'єр")
    order.calculate_total(10)
    assert_equal BigDecimal("968.8"), order.discount
    assert_equal BigDecimal("8869.2"), order.total  # 9688 − 968.8 + 150
  end

  test "самовивіз безкоштовний і не потребує адреси" do
    order = build_order(delivery_method: "Самовивіз", address: nil)
    order.calculate_total
    assert order.valid?
    assert_equal 0, order.delivery_cost
  end

  test "для доставки адреса обов'язкова" do
    assert_not build_order(address: "").valid?
  end

  test "невідомі спосіб доставки, оплати чи статус не приймаються" do
    assert_not build_order(delivery_method: "Телепорт").valid?
    assert_not build_order(payment_method: "Бартер").valid?
    assert_not build_order(status: "Загублено").valid?
  end

  test "телефон у форматі +380XXXXXXXXX" do
    assert_not build_order(phone: "12345").valid?
  end

  test "гість може оформити замовлення без облікового запису" do
    order = build_order(user: nil)
    order.calculate_total
    assert order.save
  end
end
