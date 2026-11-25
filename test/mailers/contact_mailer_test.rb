# Власний код: тести листів зворотного зв'язку
require "test_helper"

class ContactMailerTest < ActionMailer::TestCase
  test "сповіщення про нове звернення отримує лише активний персонал" do
    message = contact_messages(:guest_question)
    mail = ContactMailer.new_message(message)

    assert_equal [ users(:admin).email, users(:manager).email ].sort, mail.to.sort
    assert_equal [ message.email ], mail.reply_to
    assert_match "Нове звернення №#{message.id}", mail.subject
    assert_match "мийки з одним отвором", mail.text_part.body.to_s
    assert_match "/admin/messages/#{message.id}", mail.html_part.body.to_s
  end

  test "відповідь надходить клієнту і містить текст відповіді" do
    message = contact_messages(:buyer_answered)
    mail = ContactMailer.reply(message)

    assert_equal [ "buyer@test.ua" ], mail.to
    assert_equal [ "info@santehdim.ua" ], mail.from
    assert_match "№#{message.id}", mail.subject
    assert_match "номер накладної", mail.text_part.body.to_s
    assert_match "Вітаємо, Іван Петренко", mail.html_part.body.to_s
  end
end
