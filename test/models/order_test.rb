# Власний код: модульні тести моделі Order (сума замовлення, доставка, валідації)
require "test_helper"

class OrderTest < ActiveSupport::TestCase
  # За замовчуванням: 2 × змішувач (3899) + раковина (1890) = 9688 грн, кур'єр
  def build_order(items: [ [ :mixer, 2, 3899 ], [ :sink, 1, 1890 ] ], **attrs)
    order = Order.new({ name: "Іван", email: "ivan@test.ua", phone: "+380501112233",
                        delivery_method: delivery_methods(:courier), city: "Івано-Франківськ",
                        address: "вул. Незалежності, 10", payment_method: "При отриманні" }.merge(attrs))
    items.each { |product, quantity, price| order.order_items.build(product: products(product), quantity: quantity, price: price) }
    order
  end

  test "сума без знижки: товари + доставка" do
    order = build_order
    order.calculate_total
    assert_equal 9688, order.items_total
    assert_equal 0, order.discount
    assert_equal 150, order.delivery_cost
    assert_equal 9838, order.total
  end

  test "знижка за промокодом рахується лише від вартості товарів" do
    order = build_order
    order.calculate_total(10)
    assert_equal BigDecimal("968.8"), order.discount
    assert_equal BigDecimal("8869.2"), order.total  # 9688 − 968.8 + 150
  end

  test "Нова пошта платна, якщо товарів менше ніж на 3000 грн" do
    order = build_order(items: [ [ :sink, 1, 1890 ] ], delivery_method: delivery_methods(:nova_poshta),
                        warehouse: "Відділення №1", address: nil)
    order.calculate_total
    assert_equal 80, order.delivery_cost
    assert_equal 1970, order.total
  end

  test "Нова пошта безкоштовна від 3000 грн" do
    order = build_order(delivery_method: delivery_methods(:nova_poshta), warehouse: "Відділення №1")
    order.calculate_total
    assert_equal 0, order.delivery_cost
    assert_equal 9688, order.total
  end

  test "поріг безкоштовної доставки рахується від суми зі знижкою" do
    order = build_order(items: [ [ :sink, 1, 3200 ] ], delivery_method: delivery_methods(:nova_poshta),
                        warehouse: "Відділення №1")
    order.calculate_total
    assert_equal 0, order.delivery_cost, "3200 ≥ 3000 — безкоштовно"
    order.calculate_total(10)
    assert_equal 80, order.delivery_cost, "після знижки 2880 < 3000 — платно"
  end

  test "самовивіз безкоштовний, не потребує адреси і очищує зайві поля" do
    order = build_order(delivery_method: delivery_methods(:pickup), city: "Київ", address: "вул. Хрещатик, 1")
    order.calculate_total
    assert order.valid?
    assert_equal 0, order.delivery_cost
    assert_nil order.city
    assert_nil order.address
    assert_equal DeliveryMethod::STORE_ADDRESS, order.delivery_address
  end

  test "для Нової пошти потрібні населений пункт і відділення" do
    order = build_order(delivery_method: delivery_methods(:nova_poshta), city: "", warehouse: "")
    assert_not order.valid?
    assert order.errors[:city].any?
    assert order.errors[:warehouse].any?
  end

  test "для кур'єра потрібні населений пункт і адреса" do
    order = build_order(address: "")
    assert_not order.valid?
    assert order.errors[:address].any?
  end

  test "адреса для показу залежить від способу доставки" do
    np = build_order(delivery_method: delivery_methods(:nova_poshta), warehouse: "Відділення №5")
    np.valid?
    assert_equal "Івано-Франківськ, Відділення №5", np.delivery_address
    assert_equal "Івано-Франківськ, вул. Незалежності, 10", build_order.delivery_address
  end

  test "назва способу доставки зберігається в замовленні" do
    order = build_order
    order.valid?
    assert_equal "Кур'єр", order.delivery_name
  end

  test "без способу доставки замовлення не оформлюється" do
    order = build_order(delivery_method: nil)
    assert_not order.valid?
    assert order.errors[:delivery_method].any?
  end

  test "вимкнений спосіб доставки обрати не можна" do
    assert_not build_order(delivery_method: delivery_methods(:archived)).valid?
  end

  test "старе замовлення без адреси можна оновити (перевірка адреси лише під час оформлення)" do
    order = orders(:buyer_order)
    order.update_columns(city: nil, warehouse: nil)
    assert order.update(status: "Відправлено")
  end

  test "номер накладної — 14 цифр" do
    order = orders(:buyer_order)
    assert_not order.update(ttn: "12345")
    assert order.update(ttn: "20451234567890")
    assert_equal "https://novaposhta.ua/tracking/?cargo_number=20451234567890", order.tracking_url
  end

  test "невідомі спосіб оплати чи статус не приймаються" do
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
