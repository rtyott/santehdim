# Власний код: спосіб доставки — вартість, безкоштовна доставка від суми, тип адреси (FR-070, FR-071)
class DeliveryMethod < ApplicationRecord
  # Від типу залежить, які поля адреси потрібні під час оформлення замовлення
  KINDS = {
    "pickup" => "Самовивіз з магазину",
    "nova_poshta" => "Нова пошта (відділення або поштомат)",
    "courier" => "Кур'єр за адресою"
  }.freeze
  STORE_ADDRESS = "м. Івано-Франківськ, вул. Карпатська, 15".freeze

  has_many :orders, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true, length: { maximum: 60 }
  validates :kind, inclusion: { in: KINDS.keys }
  validates :price, numericality: { greater_than_or_equal_to: 0 }
  validates :free_from, numericality: { greater_than: 0 }, allow_nil: true
  validates :position, numericality: { only_integer: true }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :id) }

  def pickup?
    kind == "pickup"
  end

  def nova_poshta?
    kind == "nova_poshta"
  end

  def courier?
    kind == "courier"
  end

  def needs_address?
    !pickup?
  end

  def kind_name
    KINDS.fetch(kind, kind)
  end

  # Вартість доставки для суми товарів (уже зі знижкою)
  def cost_for(goods_total)
    return 0 if free_from.present? && goods_total.to_d >= free_from

    price
  end
end
