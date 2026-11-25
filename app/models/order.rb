# Власний код: модель замовлення (UC-05, FR-025, FR-027, FR-030, FR-070..FR-073, FR-080..FR-085)
class Order < ApplicationRecord
  STATUSES = [ "Нове", "Оплачено", "В обробці", "Відправлено", "Виконано", "Скасовано" ].freeze
  PAYMENT = [ "При отриманні", "Картка онлайн" ].freeze
  ONLINE_PAYMENT = "Картка онлайн".freeze

  belongs_to :user, optional: true # гість може оформити замовлення без реєстрації
  belongs_to :delivery_method
  has_many :order_items, dependent: :destroy
  has_many :products, through: :order_items
  has_many :payments, dependent: :destroy

  before_validation :copy_delivery_name
  before_validation :clear_unused_delivery_fields, on: :create

  validates :name, :email, :phone, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :phone, format: { with: /\A\+380\d{9}\z/, message: "має бути у форматі +380XXXXXXXXX" },
                    allow_blank: true
  validates :payment_method, inclusion: { in: PAYMENT }
  validates :status, inclusion: { in: STATUSES }
  validates :ttn, format: { with: /\A\d{14}\z/, message: "має складатися з 14 цифр" }, allow_blank: true
  # Поля адреси перевіряються під час оформлення; старі замовлення можна редагувати без них
  validates :city, presence: true, on: :create, if: -> { delivery_method&.needs_address? }
  validates :warehouse, presence: true, on: :create, if: -> { delivery_method&.nova_poshta? }
  validates :address, presence: true, on: :create, if: -> { delivery_method&.courier? }
  validate :delivery_method_available, on: :create
  validate :online_payment_available, on: :create
  validate :cancellation_is_final, on: :update

  # Скасування повертає товари на склад (FR-085)
  after_update :return_stock, if: -> { saved_change_to_status?(to: "Скасовано") }
  # Покупець отримує лист про кожну зміну статусу (FR-029)
  after_update_commit :notify_status_change, if: :saved_change_to_status?

  def items_total
    order_items.to_a.sum { |item| item.price * item.quantity }
  end

  # Сума замовлення: товари − знижка + доставка (FR-025, FR-071).
  # Вартість доставки зберігається в замовленні, щоб зміна тарифів не змінювала старі замовлення
  def calculate_total(discount_percent = 0)
    self.discount = (items_total * discount_percent / 100).round(2)
    goods_total = items_total - discount
    self.delivery_cost = delivery_method ? delivery_method.cost_for(goods_total) : 0
    self.total = goods_total + delivery_cost
  end

  # Адреса для показу покупцю й менеджеру
  def delivery_address
    return DeliveryMethod::STORE_ADDRESS if delivery_method&.pickup?

    [ city, warehouse.presence || address ].compact_blank.join(", ")
  end

  def paid?
    paid_at.present?
  end

  def online_payment?
    payment_method == ONLINE_PAYMENT
  end

  # Оплатити онлайн можна неоплачене й нескасоване замовлення з оплатою карткою
  def payable_online?
    online_payment? && !paid? && status != "Скасовано"
  end

  # Позначка оплати; нове замовлення переходить у статус «Оплачено»
  def mark_paid!
    update!(paid_at: Time.current, status: status == "Нове" ? "Оплачено" : status)
  end

  def tracking_url
    "https://novaposhta.ua/tracking/?cargo_number=#{ERB::Util.url_encode(ttn)}" if ttn.present?
  end

  private

  def copy_delivery_name
    self.delivery_name = delivery_method.name if delivery_method && (new_record? || delivery_method_id_changed?)
  end

  # Після перемикання способу доставки у формі можуть лишитися зайві поля — прибираємо їх
  def clear_unused_delivery_fields
    return unless delivery_method

    self.city = self.city_ref = nil if delivery_method.pickup?
    self.warehouse = self.warehouse_ref = nil unless delivery_method.nova_poshta?
    self.address = nil unless delivery_method.courier?
  end

  def online_payment_available
    errors.add(:payment_method, "— онлайн-оплата тимчасово недоступна") if online_payment? && PaymentGateway.provider.nil?
  end

  def cancellation_is_final
    errors.add(:status, "— скасоване замовлення не можна відновити") if status_changed? && status_was == "Скасовано"
  end

  def notify_status_change
    OrderMailer.status_changed(self).deliver_later
  end

  def return_stock
    order_items.includes(:product).each { |item| item.product.increment!(:stock, item.quantity) }
  end

  def delivery_method_available
    errors.add(:delivery_method, "зараз недоступний") if delivery_method && !delivery_method.active?
  end
end
