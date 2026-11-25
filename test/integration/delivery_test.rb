# Власний код: інтеграційні тести доставки — підказки «Нової пошти», адмінка, накладна (FR-070..FR-073)
require "test_helper"

class DeliveryTest < ActionDispatch::IntegrationTest
  # Тестовий клієнт «Нової пошти» без мережі
  class FakeNovaPoshta
    def cities(query)
      query.to_s.start_with?("Льв") ? [ { ref: "city-lviv", name: "Львів", area: "Львівська" } ] : []
    end

    def warehouses(city_ref, _query = nil)
      city_ref == "city-lviv" ? [ { ref: "wh-1", name: "Відділення №1: вул. Городоцька, 359" } ] : []
    end
  end

  setup { NovaPoshta.client = FakeNovaPoshta.new }
  teardown { NovaPoshta.client = nil }

  test "підказки міст у форматі JSON" do
    get delivery_cities_path(q: "Льв")
    assert_response :success
    city = response.parsed_body.first
    assert_equal [ "city-lviv", "Львів", "Львівська" ], [ city["ref"], city["name"], city["area"] ]
  end

  test "підказки відділень міста" do
    get delivery_warehouses_path(city_ref: "city-lviv")
    assert_equal "Відділення №1: вул. Городоцька, 359", response.parsed_body.first["name"]
  end

  test "оформлення з відділенням, обраним із підказок" do
    post add_to_cart_path(products(:sink))
    post orders_path, params: { order: { name: "Іван", email: "lviv@test.ua", phone: "+380501112233",
                                         delivery_method_id: delivery_methods(:nova_poshta).id,
                                         city: "Львів (Львівська обл.)", city_ref: "city-lviv",
                                         warehouse: "Відділення №1: вул. Городоцька, 359", warehouse_ref: "wh-1",
                                         payment_method: "При отриманні" } }
    order = Order.find_by!(email: "lviv@test.ua")
    assert_equal "wh-1", order.warehouse_ref
    assert_equal "Львів (Львівська обл.), Відділення №1: вул. Городоцька, 359", order.delivery_address
  end

  test "сторінка «Доставка і оплата» показує способи з бази" do
    get delivery_path
    assert_match "безкоштовно від 3 000,00 грн", response.body
    assert_no_match "Укрпошта", response.body
  end

  test "покупець не має доступу до налаштувань доставки" do
    sign_in_as users(:buyer)
    get admin_delivery_methods_path
    assert_redirected_to login_path
  end

  test "менеджер додає і редагує спосіб доставки" do
    sign_in_as users(:manager)
    get admin_delivery_methods_path
    assert_response :success

    assert_difference "DeliveryMethod.count", 1 do
      post admin_delivery_methods_path, params: { delivery_method: { name: "Meest", kind: "nova_poshta", price: 70,
                                                                     free_from: "", position: 5, active: "1" } }
    end
    meest = DeliveryMethod.find_by!(name: "Meest")
    assert_nil meest.free_from

    patch admin_delivery_method_path(meest), params: { delivery_method: { price: 65 } }
    assert_equal 65, meest.reload.price
  end

  test "помилки у формі способу доставки" do
    sign_in_as users(:manager)
    post admin_delivery_methods_path, params: { delivery_method: { name: "", kind: "pickup", price: -5 } }
    assert_response :unprocessable_entity
  end

  test "невикористаний спосіб видаляється, використаний — вимикається" do
    sign_in_as users(:manager)
    assert_difference "DeliveryMethod.count", -1 do
      delete admin_delivery_method_path(delivery_methods(:courier))
    end
    assert_no_difference "DeliveryMethod.count" do
      delete admin_delivery_method_path(delivery_methods(:nova_poshta))
    end
    assert_not delivery_methods(:nova_poshta).reload.active?
  end

  test "менеджер вносить номер накладної, покупець бачить посилання для відстеження" do
    sign_in_as users(:manager)
    patch admin_order_path(orders(:buyer_order)), params: { order: { status: "Відправлено", ttn: "20451234567890" } }
    assert_equal "20451234567890", orders(:buyer_order).reload.ttn

    sign_in_as users(:buyer)
    get order_path(orders(:buyer_order))
    assert_match "cargo_number=20451234567890", response.body
  end

  test "неправильний номер накладної не зберігається" do
    sign_in_as users(:manager)
    patch admin_order_path(orders(:buyer_order)), params: { order: { ttn: "123" } }
    assert_match "14 цифр", flash[:alert]
    assert_nil orders(:buyer_order).reload.ttn
  end
end
