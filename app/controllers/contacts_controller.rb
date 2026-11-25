# Власний код: сторінка «Контакти» з формою зворотного зв'язку (FR-060, FR-061)
class ContactsController < ApplicationController
  # Захист від спаму: не більше 5 звернень з однієї IP-адреси за 10 хвилин
  rate_limit to: 5, within: 10.minutes, only: :create,
             with: -> { redirect_to contacts_path, alert: "Забагато звернень. Спробуйте, будь ласка, пізніше." }

  def new
    @message = ContactMessage.new(name: current_user&.name, email: current_user&.email, phone: current_user&.phone)
    prefill_from_product
  end

  def create
    # Приховане поле-пастка: людина його не бачить, а спам-бот заповнює
    if params[:website].present?
      return redirect_to contacts_path, notice: success_notice
    end

    @message = ContactMessage.new(message_params.merge(user: current_user, status: "Нове"))
    if @message.save
      ContactMailer.new_message(@message).deliver_later
      redirect_to contacts_path, notice: success_notice
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def message_params
    params.require(:contact_message).permit(:name, :email, :phone, :subject, :body)
  end

  # Кнопка «Запитати про товар» на сторінці товару підставляє тему і назву товару
  def prefill_from_product
    product = Product.visible.find_by(id: params[:product_id])
    return unless product

    @message.subject = "Питання про товар"
    @message.body = "Товар: #{product.name} (арт. #{product.sku})\n\n"
  end

  def success_notice
    "Дякуємо! Звернення надіслано, ми відповімо на вашу пошту протягом робочого дня."
  end
end
