# Власний код: модульні тести моделі ContactMessage (зворотний зв'язок)
require "test_helper"

class ContactMessageTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  def build_message(**attrs)
    ContactMessage.new({ name: "Ольга", email: "olga@test.ua", subject: "Оплата",
                         body: "Чи можна оплатити замовлення частинами?" }.merge(attrs))
  end

  test "валідне звернення зберігається зі статусом «Нове»" do
    message = build_message
    assert message.save
    assert_equal "Нове", message.status
  end

  test "email нормалізується" do
    message = build_message(email: "  Olga@Test.UA ")
    message.valid?
    assert_equal "olga@test.ua", message.email
  end

  test "ім'я, email, тема і текст обов'язкові" do
    message = ContactMessage.new
    assert_not message.valid?
    %i[name email subject body].each { |attr| assert message.errors[attr].any?, "#{attr} має бути обов'язковим" }
  end

  test "тема лише зі списку" do
    assert_not build_message(subject: "Реклама казино").valid?
  end

  test "текст не коротший за 10 символів" do
    assert_not build_message(body: "Привіт").valid?
  end

  test "телефон необов'язковий, але у форматі +380XXXXXXXXX" do
    assert build_message(phone: "").valid?
    assert_not build_message(phone: "067-111-22-33").valid?
  end

  test "невідомий статус не приймається" do
    assert_not build_message(status: "Видалено").valid?
  end

  test "нові звернення — ті, на які ще не відповіли" do
    assert_includes ContactMessage.unanswered, contact_messages(:guest_question)
    assert_not_includes ContactMessage.unanswered, contact_messages(:buyer_answered)
  end

  test "відповідь закриває звернення і ставить лист клієнту в чергу" do
    message = contact_messages(:guest_question)
    assert_enqueued_emails 1 do
      assert message.reply!("Так, підійде.")
    end
    message.reload
    assert_equal "Закрито", message.status
    assert_equal "Так, підійде.", message.admin_reply
    assert message.answered?
  end

  test "порожня відповідь не зберігається і лист не надсилається" do
    message = contact_messages(:guest_question)
    assert_no_enqueued_emails do
      assert_not message.reply!("   ")
    end
    assert message.errors[:admin_reply].any?
    assert_equal "Нове", message.reload.status
  end
end
