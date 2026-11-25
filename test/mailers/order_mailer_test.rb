# Власний код: тести листів про замовлення
require "test_helper"

class OrderMailerTest < ActionMailer::TestCase
  test "підтвердження замовлення" do
    order = orders(:buyer_order)
    mail = OrderMailer.confirmation(order)

    assert_equal [ "buyer@test.ua" ], mail.to
    assert_match "Замовлення №#{order.id} прийнято", mail.subject
    body = mail.html_part.body.to_s
    assert_match products(:mixer).name, body
    assert_match "3 899,00 грн", body
    assert_match "Івано-Франківськ, Відділення №5", body
    assert_no_match "Оплатити замовлення онлайн", body
  end

  test "у підтвердженні неоплаченого онлайн-замовлення є посилання на оплату" do
    order = orders(:online_unpaid)
    mail = OrderMailer.confirmation(order)
    assert_match "/orders/#{order.id}/payment/new", mail.html_part.body.to_s
    assert_match "/orders/#{order.id}/payment/new", mail.text_part.body.to_s
  end

  test "лист про відправлення містить номер накладної" do
    order = orders(:buyer_order)
    order.assign_attributes(status: "Відправлено", ttn: "20451234567890")
    mail = OrderMailer.status_changed(order)

    assert_match "відправлено", mail.subject
    assert_match "cargo_number=20451234567890", mail.html_part.body.to_s
    assert_match "20451234567890", mail.text_part.body.to_s
  end

  test "лист про скасування оплаченого замовлення згадує повернення коштів" do
    order = orders(:online_unpaid)
    order.assign_attributes(status: "Скасовано", paid_at: Time.current)
    assert_match "буде повернуто", OrderMailer.status_changed(order).text_part.body.to_s
  end
end
