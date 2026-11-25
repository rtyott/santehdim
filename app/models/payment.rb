# Власний код: спроба оплати замовлення онлайн (FR-080..FR-084)
class Payment < ApplicationRecord
  STATUSES = %w[pending success failure reversed].freeze
  STATUS_NAMES = { "pending" => "Очікує", "success" => "Успішно", "failure" => "Відхилено",
                   "reversed" => "Повернено" }.freeze
  PROVIDERS = %w[liqpay test].freeze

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

  # Відповідь LiqPay (callback на server_url або запит статусу).
  # Повторна однакова відповідь нічого не змінює — LiqPay може надіслати callback кілька разів
  def apply_liqpay!(info)
    liqpay_status = info["status"].to_s
    external = info["payment_id"]&.to_s

    if liqpay_status == "reversed"
      update!(status: "reversed", payload: info, external_id: external || external_id)
      order.update!(paid_at: nil) if order.paid?
      return
    end
    return if success? || failure?

    case liqpay_status
    when "success", "sandbox" # sandbox — успішна оплата в тестовому режимі
      if info["amount"].to_d == amount && info["currency"] == "UAH"
        complete!(external_id: external, payload: info)
      else
        fail!(external_id: external, payload: info.merge("local_error" => "сума або валюта не збігаються"))
      end
    when "failure", "error"
      fail!(external_id: external, payload: info)
    else # processing, wait_secure тощо — оплата ще триває
      update!(payload: info)
    end
  end

  private

  # Унікальний номер спроби: LiqPay не приймає повторний order_id, тому кожна спроба — новий номер
  def generate_reference
    self.reference ||= "SD-#{order_id}-#{SecureRandom.hex(4).upcase}"
  end
end
