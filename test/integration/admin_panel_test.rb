# Власний код: інтеграційні тести адмін-панелі та розмежування доступу за ролями (NFR-004, FR-050..FR-054)
require "test_helper"

class AdminPanelTest < ActionDispatch::IntegrationTest
  test "гість не має доступу до адмін-панелі" do
    get admin_root_path
    assert_redirected_to login_path
  end

  test "покупець не має доступу до адмін-панелі" do
    sign_in_as users(:buyer)
    get admin_root_path
    assert_redirected_to login_path
  end

  test "менеджер бачить панель, але не керування користувачами" do
    sign_in_as users(:manager)
    get admin_root_path
    assert_response :success
    get admin_users_path
    assert_redirected_to admin_root_path
  end

  test "адміністратор керує користувачами" do
    sign_in_as users(:admin)
    get admin_users_path
    assert_response :success
    patch toggle_block_admin_user_path(users(:newcomer))
    assert users(:newcomer).reload.blocked
  end

  test "адміністратор не може заблокувати сам себе" do
    sign_in_as users(:admin)
    patch toggle_block_admin_user_path(users(:admin))
    assert_not users(:admin).reload.blocked
  end

  test "менеджер додає товар" do
    sign_in_as users(:manager)
    get new_admin_product_path
    assert_response :success
    assert_difference "Product.count", 1 do
      post admin_products_path, params: { product: { name: "Сифон для раковини", sku: "SF-1",
                                                     category_id: categories(:sinks).id, price: 350, stock: 10 } }
    end
    assert_redirected_to admin_products_path
  end

  test "товар із замовлень не видаляється, а приховується" do
    sign_in_as users(:manager)
    assert_no_difference "Product.count" do
      delete admin_product_path(products(:mixer))
    end
    assert products(:mixer).reload.hidden
  end

  test "менеджер публікує відгук" do
    sign_in_as users(:manager)
    patch admin_review_path(reviews(:pending_review))
    assert reviews(:pending_review).reload.approved
  end

  test "менеджер змінює статус замовлення" do
    sign_in_as users(:manager)
    patch admin_order_path(orders(:buyer_order)), params: { order: { status: "Відправлено" } }
    assert_equal "Відправлено", orders(:buyer_order).reload.status
  end
end
