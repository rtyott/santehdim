# Власний код: модульні тести моделі DeliveryMethod
require "test_helper"

class DeliveryMethodTest < ActiveSupport::TestCase
  test "вартість з урахуванням безкоштовної доставки від суми" do
    nova_poshta = delivery_methods(:nova_poshta)
    assert_equal 80, nova_poshta.cost_for(2999.99)
    assert_equal 0, nova_poshta.cost_for(3000)
    assert_equal 150, delivery_methods(:courier).cost_for(100_000), "без порогу доставка завжди платна"
  end

  test "типи доставки визначають потрібні поля" do
    assert delivery_methods(:pickup).pickup?
    assert_not delivery_methods(:pickup).needs_address?
    assert delivery_methods(:nova_poshta).needs_address?
    assert delivery_methods(:courier).courier?
  end

  test "назва обов'язкова й унікальна, тип лише зі списку" do
    assert_not DeliveryMethod.new(kind: "pickup", price: 0).valid?
    assert_not DeliveryMethod.new(name: "Нова пошта", kind: "nova_poshta", price: 80).valid?
    assert_not DeliveryMethod.new(name: "Дрон", kind: "drone", price: 500).valid?
  end

  test "вартість не від'ємна, поріг більший за нуль" do
    assert_not DeliveryMethod.new(name: "Тест", kind: "courier", price: -1).valid?
    assert_not DeliveryMethod.new(name: "Тест", kind: "courier", price: 10, free_from: 0).valid?
    assert DeliveryMethod.new(name: "Тест", kind: "courier", price: 10, free_from: nil).valid?
  end

  test "покупцям показуються лише увімкнені способи за порядком" do
    assert_equal %w[Самовивіз Нова\ пошта Кур'єр], DeliveryMethod.active.ordered.map(&:name)
  end

  test "спосіб із замовленнями не видаляється" do
    assert_not delivery_methods(:nova_poshta).destroy
  end
end
