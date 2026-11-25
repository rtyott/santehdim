# Власний код: модель замовлення (UC-05, FR-025, FR-027, FR-030)
class Order < ApplicationRecord
  STATUSES = [ "Нове", "Оплачено", "В обробці", "Відправлено", "Виконано", "Скасовано" ].freeze
  DELIVERY = { "Самовивіз" => 0, "Нова пошта" => 80, "Кур'єр" => 150 }.freeze
  PAYMENT = [ "При отриманні", "Картка онлайн" ].freeze

  belongs_to :user, optional: true # гість може оформити замовлення без реєстрації
  has_many :order_items, dependent: :destroy
  has_many :products, through: :order_items

  validates :name, :email, :phone, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :phone, format: { with: /\A\+380\d{9}\z/, message: "має бути у форматі +380XXXXXXXXX" },
                    allow_blank: true
  validates :delivery_method, inclusion: { in: DELIVERY.keys }
  validates :payment_method, inclusion: { in: PAYMENT }
  validates :status, inclusion: { in: STATUSES }
  validates :address, presence: true, unless: -> { delivery_method == "Самовивіз" }

  def items_total
    order_items.to_a.sum { |item| item.price * item.quantity }
  end

  def delivery_cost
    DELIVERY.fetch(delivery_method, 0)
  end

  # Сума замовлення з урахуванням знижки та доставки (FR-025)
  def calculate_total(discount_percent = 0)
    self.discount = (items_total * discount_percent / 100).round(2)
    self.total = items_total - discount + delivery_cost
  end
end
