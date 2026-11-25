# Власний код: модульні тести моделі Product (наповнення товару)
require "test_helper"

class ProductTest < ActiveSupport::TestCase
  def build_product(**attrs)
    Product.new({ category: categories(:kitchen), name: "Новий змішувач", sku: "NEW-1",
                  price: 1000, stock: 3 }.merge(attrs))
  end

  test "валідний товар зберігається" do
    assert build_product.save
  end

  test "назва, артикул і ціна обов'язкові" do
    product = Product.new(category: categories(:kitchen))
    assert_not product.valid?
    assert product.errors[:name].any?
    assert product.errors[:sku].any?
  end

  test "ціна має бути більшою за нуль" do
    assert_not build_product(price: 0).valid?
    assert_not build_product(price: -5).valid?
  end

  test "залишок не може бути від'ємним" do
    assert_not build_product(stock: -1).valid?
    assert build_product(stock: 0).valid?
  end

  test "артикул унікальний" do
    assert_not build_product(sku: products(:mixer).sku).valid?
  end

  test "текст для пошуку формується в нижньому регістрі, включно з кирилицею" do
    product = build_product(name: "Змішувач ГРОХЕ", brand: "Grohe")
    product.save!
    assert_includes product.search_text, "змішувач грохе"
    assert_includes product.search_text, "grohe"
  end

  test "приховані товари не потрапляють у вітрину" do
    assert_not_includes Product.visible, products(:hidden_product)
    assert_includes Product.visible, products(:mixer)
  end

  test "наявність на складі" do
    assert products(:mixer).in_stock?
    assert_not products(:out_of_stock).in_stock?
  end

  test "середній рейтинг рахується лише за опублікованими відгуками" do
    assert_equal 5.0, products(:mixer).average_rating
    assert_nil products(:sink).average_rating
  end
end
