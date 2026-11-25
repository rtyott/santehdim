# Власний код: інтеграційні тести особистого кабінету — профіль і пароль (FR-016, FR-017)
require "test_helper"

class AccountTest < ActionDispatch::IntegrationTest
  def change_password(current:, new_password:, confirmation: new_password)
    patch account_password_path, params: { user: { current_password: current, password: new_password,
                                                   password_confirmation: confirmation } }
  end

  test "гість не потрапляє на сторінки кабінету" do
    get edit_account_path
    assert_redirected_to login_path
    get account_password_path
    assert_redirected_to login_path
  end

  test "покупець редагує профіль" do
    sign_in_as users(:buyer)
    get edit_account_path
    assert_response :success

    patch account_path, params: { user: { name: "Іван Петренко-Новий", phone: "+380671119999", email: "ivan.new@test.ua" } }
    assert_redirected_to account_path
    user = users(:buyer).reload
    assert_equal "Іван Петренко-Новий", user.name
    assert_equal "+380671119999", user.phone
    assert_equal "ivan.new@test.ua", user.email
  end

  test "профіль з помилками не зберігається" do
    sign_in_as users(:buyer)
    patch account_path, params: { user: { name: "", email: users(:admin).email } }
    assert_response :unprocessable_entity
    assert_equal "Іван Петренко", users(:buyer).reload.name
  end

  test "через профіль не можна змінити собі роль" do
    sign_in_as users(:buyer)
    patch account_path, params: { user: { name: "Іван", role: "admin" } }
    assert_equal "customer", users(:buyer).reload.role
  end

  test "зміна пароля" do
    sign_in_as users(:buyer)
    change_password(current: "password123", new_password: "newpass456")
    assert_redirected_to account_path

    delete logout_path
    sign_in_as users(:buyer), password: "password123"
    assert_response :unprocessable_entity, "старий пароль більше не діє"
    sign_in_as users(:buyer), password: "newpass456"
    assert_redirected_to account_path
  end

  test "без правильного поточного пароля пароль не змінюється" do
    sign_in_as users(:buyer)
    change_password(current: "wrong-pass1", new_password: "newpass456")
    assert_response :unprocessable_entity
    assert users(:buyer).reload.authenticate("password123")
  end

  test "новий пароль перевіряється: підтвердження, довжина, літери й цифри" do
    sign_in_as users(:buyer)
    change_password(current: "password123", new_password: "newpass456", confirmation: "other456")
    assert_response :unprocessable_entity
    change_password(current: "password123", new_password: "short1")
    assert_response :unprocessable_entity
    change_password(current: "password123", new_password: "")
    assert_response :unprocessable_entity
    assert users(:buyer).reload.authenticate("password123")
  end

  test "після зміни пароля вхід на іншому пристрої скасовується" do
    phone = open_session
    phone.post login_path, params: { email: users(:buyer).email, password: "password123" }
    phone.get account_path
    assert_equal 200, phone.response.status

    sign_in_as users(:buyer)
    change_password(current: "password123", new_password: "newpass456")
    get account_path
    assert_response :success, "на цьому пристрої вхід зберігається"

    phone.get account_path
    assert_equal login_path, URI(phone.response.location).path
  end
end
