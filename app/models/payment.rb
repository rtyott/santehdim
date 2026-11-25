# Власний код: спроба оплати замовлення онлайн (FR-080..FR-084)
class Payment < ApplicationRecord
  STATUSES = %w[pending success failure].freeze
  STATUS_NAMES = { "pending" => "Очікує", "success" => "Успішно", "failure" => "Відхилено" }.freeze
  PROVIDERS = %w[test].freeze # навчальний платіжний шлюз

  belongs_to :order

  before_validation :generate_reference, on: :create

  validates :provider, inclusion: { in: PROVIDERS }
  validates :status, inclusion: { in: STATUSES }
  validates :amount, numericality: { greater_than: 0 }
  validates :reference, presence: true, uniqueness: true

  scope :pending, -> { where(status: "pending") }

  STATUSES.each do |name|
    define_method(:"#{name}?") { status == name }
  end

  def status_name
    STATUS_NAMES.fetch(status, status)
  end

  # Успішна оплата: платіж і замовлення оновлюються разом
  def complete!(external_id: nil, payload: nil)
    transaction do
      update!(status: "success", external_id: external_id, payload: payload, paid_at: Time.current)
      order.mark_paid!
    end
  end

  def fail!(external_id: nil, payload: nil)
    update!(status: "failure", external_id: external_id, payload: payload)
  end

  private

  # Унікальний номер кожної спроби оплати
  def generate_reference
    self.reference ||= "SD-#{order_id}-#{SecureRandom.hex(4).upcase}"
  end
end
