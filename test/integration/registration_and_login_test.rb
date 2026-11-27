# Власний код: інтеграційні тести реєстрації, входу і виходу (UC-01, UC-02)
require "test_helper"

class RegistrationAndLoginTest < ActionDispatch::IntegrationTest
  test "відвідувач реєструється і одразу потрапляє в кабінет" do
    assert_difference "User.count", 1 do
      post signup_path, params: { user: { name: "Новий Покупець", email: "new@test.ua", phone: "+380991234567",
                                          password: "secret123", password_confirmation: "secret123" } }
    end
    assert_redirected_to account_path
    follow_redirect!
    assert_response :success
    assert_match "Новий Покупець", response.body
  end

  test "під час реєстрації не можна призначити собі роль адміністратора" do
    post signup_path, params: { user: { name: "Хитрун", email: "hacker@test.ua", role: "admin",
                                        password: "secret123", password_confirmation: "secret123" } }
    assert_equal "customer", User.find_by(email: "hacker@test.ua").role
  end

  test "реєстрація з помилками повертає форму" do
    assert_no_difference "User.count" do
      post signup_path, params: { user: { name: "", email: "bad", password: "1", password_confirmation: "2" } }
    end
    assert_response :unprocessable_entity
  end

  test "покупець входить і потрапляє в кабінет" do
    sign_in_as users(:buyer)
    assert_redirected_to account_path
  end

  test "персонал після входу потрапляє в адмін-панель" do
    sign_in_as users(:manager)
    assert_redirected_to admin_root_path
  end

  test "неправильний пароль" do
    sign_in_as users(:buyer), password: "wrong-pass1"
    assert_response :unprocessable_entity
    get account_path
    assert_redirected_to login_path
  end

  test "заблокований користувач не може увійти" do
    sign_in_as users(:blocked)
    assert_response :unprocessable_entity
    assert_match "заблоковано", response.body
    get account_path
    assert_redirected_to login_path
  end

  test "кошик гостя зберігається після входу" do
    post add_to_cart_path(products(:mixer))
    sign_in_as users(:buyer)
    assert_equal 1, session[:cart][products(:mixer).id.to_s]
  end

  test "після виходу кошик і обране порожні" do
    sign_in_as users(:buyer)
    post add_to_cart_path(products(:mixer))
    post toggle_favorite_path(products(:mixer))
    delete logout_path
    get cart_path
    assert_empty session[:cart].to_h
    assert_empty Array(session[:favorites])
  end

  test "кошик одного покупця не переходить до іншого при зміні облікового запису" do
    sign_in_as users(:buyer)
    post add_to_cart_path(products(:mixer))
    sign_in_as users(:newcomer)
    assert_redirected_to account_path
    assert_empty session[:cart].to_h
  end

  test "вихід з облікового запису" do
    sign_in_as users(:buyer)
    delete logout_path
    assert_redirected_to root_path
    get account_path
    assert_redirected_to login_path
  end
end
