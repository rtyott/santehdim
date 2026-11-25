# Власний код: онлайн-оплата замовлення через навчальний платіжний шлюз (FR-080..FR-084)
class PaymentsController < ApplicationController
  before_action :set_order, only: :new
  before_action :set_test_payment, only: :test_complete

  # Сторінка оплати з кнопками імітації успішної оплати або відмови банку
  def new
    return redirect_to(order_path(@order), alert: access_denied_message) unless order_accessible?(@order)
    return redirect_to(order_path(@order), notice: "Замовлення вже оплачено") if @order.paid?
    return redirect_to(order_path(@order), alert: "Це замовлення не можна оплатити онлайн") unless @order.payable_online?

    provider = PaymentGateway.provider
    return redirect_to(order_path(@order), alert: "Онлайн-оплата тимчасово недоступна") unless provider

    # Незавершена спроба з тією ж сумою використовується повторно, щоб не плодити записи
    @payment = @order.payments.pending.where(provider: provider, amount: @order.total).last ||
               @order.payments.create!(provider: provider, amount: @order.total)
  end

  # Результат оплати: успіх або відмова банку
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
    @payment = Payment.pending.find_by(id: params[:id], provider: PaymentGateway::PROVIDER)
    unless @payment && PaymentGateway.test_mode? && order_accessible?(@payment.order)
      redirect_to root_path, alert: "Платіж не знайдено"
    end
  end

  def access_denied_message
    "Замовлення не знайдено"
  end
end
