# Власний код: коли покупець отримує листи про замовлення (FR-028, FR-029)
require "test_helper"

class OrderEmailsTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "після оформлення замовлення покупцю йде лист-підтвердження" do
    post add_to_cart_path(products(:sink))
    perform_enqueued_jobs do
      post orders_path, params: { order: { name: "Іван", email: "mail@test.ua", phone: "+380501112233",
                                           delivery_method_id: delivery_methods(:pickup).id,
                                           payment_method: "При отриманні" } }
    end
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "mail@test.ua" ], mail.to
    assert_match "прийнято", mail.subject
  end

  test "зміна статусу в адмінці надсилає лист покупцю" do
    sign_in_as users(:manager)
    assert_enqueued_emails 1 do
      patch admin_order_path(orders(:buyer_order)), params: { order: { status: "Відправлено", ttn: "20451234567890" } }
    end
  end

  test "збереження без зміни статусу (лише ТТН) листа не надсилає" do
    sign_in_as users(:manager)
    assert_no_enqueued_emails do
      patch admin_order_path(orders(:buyer_order)), params: { order: { status: orders(:buyer_order).status, ttn: "20451234567890" } }
    end
  end

  test "успішна оплата надсилає лист «Оплачено»" do
    assert_enqueued_emails 1 do
      orders(:online_unpaid).payments.create!(provider: "test", amount: 1890).complete!
    end
  end
end
