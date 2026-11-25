# Власний код: інтеграційні тести керування категоріями (FR-055)
require "test_helper"

class AdminCategoriesTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:manager) }

  test "менеджер бачить дерево категорій" do
    get admin_categories_path
    assert_response :success
    assert_match "Змішувачі", response.body
    assert_match "Для кухні", response.body
  end

  test "створення кореневої категорії і підкатегорії" do
    assert_difference "Category.count", 2 do
      post admin_categories_path, params: { category: { name: "Опалення", position: 7 } }
      post admin_categories_path, params: { category: { name: "Радіатори", parent_id: Category.find_by!(name: "Опалення").id } }
    end
    assert_equal "Опалення", Category.find_by!(name: "Радіатори").parent.name

    get root_path
    assert_match "Опалення", response.body, "нова категорія з'являється в меню вітрини"
  end

  test "форма підкатегорії підставляє батьківську категорію" do
    get new_admin_category_path(parent_id: categories(:sinks).id)
    assert_select "select[name=?] option[selected][value=?]", "category[parent_id]", categories(:sinks).id.to_s
  end

  test "у формі редагування не можна обрати саму категорію чи її підкатегорії батьківськими" do
    get edit_admin_category_path(categories(:mixers))
    assert_select "select[name=?] option[value=?]", "category[parent_id]", categories(:kitchen).id.to_s, count: 0
    assert_select "select[name=?] option[value=?]", "category[parent_id]", categories(:sinks).id.to_s
  end

  test "перейменування і помилки у формі" do
    patch admin_category_path(categories(:sinks)), params: { category: { name: "Умивальники" } }
    assert_equal "Умивальники", categories(:sinks).reload.name

    patch admin_category_path(categories(:mixers)), params: { category: { parent_id: categories(:kitchen).id } }
    assert_response :unprocessable_entity
  end

  test "порожню категорію можна видалити, з товарами чи підкатегоріями — ні" do
    empty = Category.create!(name: "Порожня")
    assert_difference "Category.count", -1 do
      delete admin_category_path(empty)
    end

    assert_no_difference "Category.count" do
      delete admin_category_path(categories(:sinks))
    end
    assert_match "є товари", flash[:alert]

    assert_no_difference "Category.count" do
      delete admin_category_path(categories(:mixers))
    end
    assert_match "підкатегорії", flash[:alert]
  end

  test "покупець не має доступу до категорій в адмінці" do
    sign_in_as users(:buyer)
    get admin_categories_path
    assert_redirected_to login_path
  end
end
