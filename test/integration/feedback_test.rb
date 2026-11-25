# Власний код: інтеграційні тести зворотного зв'язку — від форми до відповіді менеджера (FR-060..FR-064)
require "test_helper"

class FeedbackTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  MESSAGE_PARAMS = { name: "Ольга Мельник", email: "olga@test.ua", phone: "+380931112233",
                     subject: "Повернення та гарантія", body: "Яка гарантія на змішувачі Grohe?" }.freeze

  test "сторінка контактів відкривається з формою" do
    get contacts_path
    assert_response :success
    assert_select "form[action=?]", contacts_path
    assert_select "select[name=?]", "contact_message[subject]"
  end

  test "для покупця, що увійшов, ім'я та email підставляються автоматично" do
    sign_in_as users(:buyer)
    get contacts_path
    assert_select "input[name=?][value=?]", "contact_message[email]", "buyer@test.ua"
  end

  test "кнопка «Запитати про товар» підставляє тему і товар" do
    get contacts_path(product_id: products(:mixer).id)
    assert_select "option[selected][value=?]", "Питання про товар"
    assert_match "арт. #{products(:mixer).sku}", response.body
  end

  test "гість надсилає звернення, персонал отримує лист" do
    assert_difference "ContactMessage.count", 1 do
      assert_enqueued_emails 1 do
        post contacts_path, params: { contact_message: MESSAGE_PARAMS }
      end
    end
    assert_redirected_to contacts_path
    assert_match "Дякуємо", flash[:notice]

    message = ContactMessage.find_by!(email: "olga@test.ua")
    assert_nil message.user
    assert_equal "Нове", message.status
  end

  test "звернення покупця прив'язується до його облікового запису" do
    sign_in_as users(:newcomer)
    post contacts_path, params: { contact_message: MESSAGE_PARAMS }
    assert_equal users(:newcomer), ContactMessage.find_by!(email: "olga@test.ua").user
  end

  test "статус і відповідь не можна підставити з форми" do
    post contacts_path, params: { contact_message: MESSAGE_PARAMS.merge(status: "Закрито", admin_reply: "Фейк") }
    message = ContactMessage.find_by!(email: "olga@test.ua")
    assert_equal "Нове", message.status
    assert_nil message.admin_reply
  end

  test "звернення з помилками повертає форму і не надсилає лист" do
    assert_no_difference "ContactMessage.count" do
      assert_no_enqueued_emails do
        post contacts_path, params: { contact_message: MESSAGE_PARAMS.merge(email: "not-an-email", body: "Коротко") }
      end
    end
    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end

  test "спам-бот, що заповнив поле-пастку, нічого не створює" do
    assert_no_difference "ContactMessage.count" do
      post contacts_path, params: { website: "http://spam.example", contact_message: MESSAGE_PARAMS }
    end
    assert_redirected_to contacts_path
  end

  test "покупець бачить свої звернення і відповіді в кабінеті" do
    sign_in_as users(:buyer)
    get account_path
    assert_match "Мої звернення", response.body
    assert_match "номер накладної", response.body
  end

  test "покупець і гість не мають доступу до звернень в адмінці" do
    get admin_messages_path
    assert_redirected_to login_path
    sign_in_as users(:buyer)
    get admin_message_path(contact_messages(:guest_question))
    assert_redirected_to login_path
  end

  test "менеджер бачить список звернень і фільтрує за статусом" do
    sign_in_as users(:manager)
    get admin_messages_path
    assert_response :success
    assert_match "Петро Іваненко", response.body
    assert_match "Іван Петренко", response.body

    get admin_messages_path(status: "Нове")
    assert_match "Петро Іваненко", response.body
    assert_no_match "Коли відправите моє замовлення", response.body
  end

  test "менеджер змінює статус звернення" do
    sign_in_as users(:manager)
    get admin_message_path(contact_messages(:guest_question))
    assert_response :success
    patch admin_message_path(contact_messages(:guest_question)), params: { contact_message: { status: "В роботі" } }
    assert_equal "В роботі", contact_messages(:guest_question).reload.status
  end

  test "менеджер відповідає — звернення закривається, клієнту йде лист" do
    sign_in_as users(:manager)
    message = contact_messages(:guest_question)
    assert_enqueued_emails 1 do
      post reply_admin_message_path(message), params: { contact_message: { admin_reply: "Так, підійде до будь-якої мийки." } }
    end
    assert_redirected_to admin_message_path(message)
    assert_equal "Закрито", message.reload.status
    assert message.answered?
  end

  test "порожню відповідь надіслати не можна" do
    sign_in_as users(:manager)
    post reply_admin_message_path(contact_messages(:guest_question)), params: { contact_message: { admin_reply: "" } }
    assert_response :unprocessable_entity
    assert_not contact_messages(:guest_question).reload.answered?
  end

  test "кількість нових звернень видно на огляді адмін-панелі" do
    sign_in_as users(:admin)
    get admin_root_path
    assert_match "нових звернень", response.body
  end
end
