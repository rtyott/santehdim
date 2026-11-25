# Власний код: модульні тести моделі User (реєстрація, UC-01)
require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(**attrs)
    User.new({ name: "Тест", email: "new@test.ua", phone: "+380991112233",
               password: "secret123", password_confirmation: "secret123" }.merge(attrs))
  end

  test "валідний користувач зберігається з роллю покупця" do
    user = build_user
    assert user.save
    assert_equal "customer", user.role
  end

  test "email нормалізується: пробіли прибираються, регістр нижній" do
    user = build_user(email: "  New.User@Test.UA ")
    user.valid?
    assert_equal "new.user@test.ua", user.email
  end

  test "email має бути унікальним без урахування регістру" do
    user = build_user(email: "BUYER@test.ua")
    assert_not user.valid?
    assert user.errors[:email].any?
  end

  test "пароль коротший за 8 символів не приймається" do
    user = build_user(password: "abc12", password_confirmation: "abc12")
    assert_not user.valid?
    assert user.errors[:password].any?
  end

  test "пароль має містити і літери, і цифри" do
    assert_not build_user(password: "onlyletters", password_confirmation: "onlyletters").valid?
    assert_not build_user(password: "12345678", password_confirmation: "12345678").valid?
  end

  test "телефон приймається лише у форматі +380XXXXXXXXX" do
    assert_not build_user(phone: "0501112233").valid?
    assert build_user(phone: "").valid?, "телефон необов'язковий"
  end

  test "невідома роль не приймається" do
    assert_not build_user(role: "superuser").valid?
  end

  test "ролі персоналу" do
    assert users(:admin).admin?
    assert users(:admin).staff?
    assert users(:manager).staff?
    assert_not users(:manager).admin?
    assert_not users(:buyer).staff?
    assert_equal "Покупець", users(:buyer).role_name
  end

  test "пароль перевіряється через bcrypt" do
    assert users(:buyer).authenticate("password123")
    assert_not users(:buyer).authenticate("wrong-password")
  end
end
