# Власний код: онлайн-оплата замовлення — сторінка оплати, callback LiqPay, тестовий шлюз (FR-080..FR-084)
class PaymentsController < ApplicationController
  # LiqPay надсилає callback і повертає покупця POST-запитом зі свого домену — без CSRF-токена
  skip_forgery_protection only: [ :liqpay_callback, :result ]
  skip_before_action :load_nav_categories, only: [ :liqpay_callback, :result ]

  before_action :set_order, only: [ :new, :result ]
  before_action :set_test_payment, only: :test_complete

  # Сторінка оплати: для LiqPay — кнопка переходу на її сторінку, для тестового шлюзу — кнопки імітації
  def new
    return redirect_to(order_path(@order), alert: access_denied_message) unless order_accessible?(@order)
    return redirect_to(order_path(@order), notice: "Замовлення вже оплачено") if @order.paid?
    return redirect_to(order_path(@order), alert: "Це замовлення не можна оплатити онлайн") unless @order.payable_online?

    provider = PaymentGateway.provider
    return redirect_to(order_path(@order), alert: "Онлайн-оплата тимчасово недоступна") unless provider

    # Незавершена спроба з тією ж сумою використовується повторно, щоб не плодити записи
    @payment = @order.payments.pending.where(provider: provider, amount: @order.total).last ||
               @order.payments.create!(provider: provider, amount: @order.total)
    @liqpay = Liqpay.default if provider == "liqpay"
    @checkout = @liqpay.checkout_params(@payment, result_url: result_order_payment_url(@order),
                                                  server_url: liqpay_callback_url) if @liqpay
  end

  # Повернення покупця з LiqPay. Сесію тут не змінюємо (запит може прийти без cookie),
  # лише уточнюємо статус і переводимо на сторінку замовлення
  def result
    payment = @order.payments.where(provider: "liqpay").order(:id).last
    if payment&.pending? && Liqpay.configured?
      info = Liqpay.default.status(payment.reference)
      payment.apply_liqpay!(info) if info && info["order_id"] == payment.reference
    end
    redirect_to order_path(@order)
  end

  # server_url: LiqPay повідомляє результат оплати (сервер → сервер)
  def liqpay_callback
    liqpay = Liqpay.default
    return head(:bad_request) unless liqpay&.valid_signature?(params[:data], params[:signature])

    info = liqpay.decode(params[:data])
    payment = Payment.find_by(provider: "liqpay", reference: info["order_id"])
    return head(:not_found) unless payment

    payment.apply_liqpay!(info)
    head :ok
  end

  # Тестовий шлюз: імітація успішної оплати або відмови банку
  def test_complete
    if params[:outcome] == "success"
      @payment.complete!(external_id: "TEST-#{SecureRandom.hex(4).upcase}", payload: { "outcome" => "success" })
      redirect_to order_path(@payment.order), notice: "Оплату отримано. Дякуємо!"
    else
      @payment.fail!(payload: { "outcome" => "failure" })
      redirect_to order_path(@payment.order), alert: "Банк відхилив оплату. Спробуйте ще раз або оберіть оплату при отриманні."
    end
  end

  private

  def set_order
    @order = Order.find(params[:order_id])
  end

  def set_test_payment
    @payment = Payment.pending.find_by(id: params[:id], provider: "test")
    unless @payment && PaymentGateway.test_mode? && order_accessible?(@payment.order)
      redirect_to root_path, alert: "Платіж не знайдено"
    end
  end

  def access_denied_message
    "Замовлення не знайдено"
  end
end
