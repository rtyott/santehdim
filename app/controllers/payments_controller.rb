# Власний код: онлайн-оплата замовлення через навчальний платіжний шлюз (FR-080..FR-084)
class PaymentsController < ApplicationController
  before_action :set_order, only: :new
  before_action :set_test_payment, only: :pay

  # Сторінка оплати з формою даних картки
  def new
    return redirect_to(order_path(@order), alert: access_denied_message) unless order_accessible?(@order)
    return redirect_to(order_path(@order), notice: "Замовлення вже оплачено") if @order.paid?
    return redirect_to(order_path(@order), alert: "Це замовлення не можна оплатити онлайн") unless @order.payable_online?

    provider = PaymentGateway.provider
    return redirect_to(order_path(@order), alert: "Онлайн-оплата тимчасово недоступна") unless provider

    # Незавершена спроба з тією ж сумою використовується повторно, щоб не плодити записи
    @payment = @order.payments.pending.where(provider: provider, amount: @order.total).last ||
               @order.payments.create!(provider: provider, amount: @order.total)
    @card = CardDetails.new
  end

  # Оплата карткою. Дані картки лише перевіряються і не зберігаються:
  # в історії оплати лишаються тип картки та останні 4 цифри
  def pay
    @card = CardDetails.new(card_params)
    unless @card.valid?
      @order = @payment.order
      return render(:new, status: :unprocessable_entity)
    end

    if @card.declined?
      @payment.fail!(payload: { "card" => @card.masked, "outcome" => "declined" })
      redirect_to order_path(@payment.order), alert: "Банк відхилив оплату. Спробуйте іншу картку або оберіть оплату при отриманні."
    else
      @payment.complete!(external_id: "TEST-#{SecureRandom.hex(4).upcase}", payload: { "card" => @card.masked, "outcome" => "success" })
      redirect_to order_path(@payment.order), notice: "Оплату отримано. Дякуємо!"
    end
  end

  private

  def set_order
    @order = Order.find(params[:order_id])
  end

  def card_params
    params.fetch(:card, {}).permit(:card_number, :expiry, :cvv)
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
