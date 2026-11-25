# Власний код: інтеграційні тести каталогу, пошуку і відгуків (FR-020..FR-023, FR-042, FR-043)
require "test_helper"

class CatalogAndReviewsTest < ActionDispatch::IntegrationTest
  test "головна сторінка відкривається" do
    get root_path
    assert_response :success
    assert_match "Змішувачі", response.body
  end

  test "каталог не показує приховані товари" do
    get products_path
    assert_response :success
    assert_match products(:mixer).name, response.body
    assert_no_match products(:hidden_product).name, response.body
  end

  test "пошук не залежить від регістру" do
    get products_path, params: { q: "GROHE eurosmart" }
    assert_match products(:mixer).name, response.body
    assert_no_match products(:sink).name, response.body
  end

  test "категорія показує товари своїх підкатегорій" do
    get products_path, params: { category_id: categories(:mixers).id }
    assert_match products(:mixer).name, response.body
    assert_no_match products(:sink).name, response.body
  end

  test "фільтр «лише в наявності»" do
    get products_path, params: { in_stock: "1" }
    assert_no_match products(:out_of_stock).name, response.body
  end

  test "сторінка товару показує лише опубліковані відгуки" do
    get product_path(products(:mixer))
    assert_response :success
    assert_match reviews(:approved_review).body, response.body
    assert_no_match reviews(:pending_review).body, response.body
  end

  test "сторінка прихованого товару недоступна" do
    get product_path(products(:hidden_product))
    assert_response :not_found
  end

  test "гість не може залишити відгук" do
    assert_no_difference "Review.count" do
      post product_reviews_path(products(:mixer)), params: { review: { rating: 5, body: "Супер" } }
    end
    assert_redirected_to login_path
  end

  test "покупець залишає відгук, і він потрапляє на модерацію" do
    sign_in_as users(:buyer)
    assert_difference "Review.count", 1 do
      post product_reviews_path(products(:mixer)), params: { review: { rating: 4, body: "Працює добре" } }
    end
    assert_not Review.find_by!(body: "Працює добре").approved
  end

  test "відгук на некуплений товар не приймається" do
    sign_in_as users(:newcomer)
    assert_no_difference "Review.count" do
      post product_reviews_path(products(:sink)), params: { review: { rating: 5, body: "Не купував" } }
    end
    assert_match "лише на товар, який ви купували", flash[:alert]
  end

  test "обране: додавання і прибирання товару" do
    post toggle_favorite_path(products(:mixer))
    assert_includes session[:favorites], products(:mixer).id
    post toggle_favorite_path(products(:mixer))
    assert_not_includes session[:favorites], products(:mixer).id
  end
end
