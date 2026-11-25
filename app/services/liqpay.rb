require "net/http"

# Власний код: інтеграція з LiqPay (ПриватБанк) — оплата карткою, Apple Pay, Google Pay (FR-081..FR-083).
# Ключі: credentials (liqpay: public_key, private_key, sandbox) або змінні LIQPAY_PUBLIC_KEY, LIQPAY_PRIVATE_KEY.
# Підпис запиту: base64(sha1(private_key + data + private_key)), де data — base64(JSON параметрів).
class Liqpay
  CHECKOUT_URL = "https://www.liqpay.ua/api/3/checkout".freeze
  API_URL = URI("https://www.liqpay.ua/api/request")

  class << self
    attr_writer :default # у тестах сюди підставляється клієнт із тестовими ключами або nil

    # Клієнт із ключами застосунку або nil, якщо ключів немає
    def default
      return @default if defined?(@default)

      config = Rails.application.credentials.liqpay || {}
      public_key = config[:public_key].presence || ENV["LIQPAY_PUBLIC_KEY"].presence
      private_key = config[:private_key].presence || ENV["LIQPAY_PRIVATE_KEY"].presence
      sandbox = config.key?(:sandbox) ? config[:sandbox] : ENV.fetch("LIQPAY_SANDBOX", "1") == "1"
      @default = (new(public_key: public_key, private_key: private_key, sandbox: sandbox) if public_key && private_key)
    end

    def configured?
      default.present?
    end
  end

  attr_reader :public_key

  def initialize(public_key:, private_key:, sandbox: true)
    @public_key = public_key
    @private_key = private_key
    @sandbox = sandbox
  end

  def sandbox?
    @sandbox
  end

  # Параметри для форми, яка переводить покупця на сторінку оплати LiqPay
  def checkout_params(payment, result_url:, server_url:)
    params = { version: 3, public_key: public_key, action: "pay", amount: payment.amount.to_f, currency: "UAH",
               description: "Оплата замовлення №#{payment.order_id} — СантехДім", order_id: payment.reference,
               language: "uk", result_url: result_url, server_url: server_url }
    params[:sandbox] = 1 if sandbox?
    data = encode(params)
    { data: data, signature: sign(data) }
  end

  def sign(data)
    Base64.strict_encode64(OpenSSL::Digest::SHA1.digest(@private_key + data + @private_key))
  end

  # Перевірка, що callback справді надіслав LiqPay, а не хтось інший
  def valid_signature?(data, signature)
    data.present? && signature.present? && ActiveSupport::SecurityUtils.secure_compare(sign(data), signature.to_s)
  end

  def decode(data)
    JSON.parse(Base64.decode64(data))
  end

  # Запит статусу платежу. Потрібен, коли LiqPay не може достукатися до server_url (наприклад, на localhost)
  def status(reference)
    data = encode(version: 3, public_key: public_key, action: "status", order_id: reference)
    JSON.parse(post_api(data, sign(data)))
  rescue StandardError => e
    Rails.logger.warn("[LiqPay] status #{reference}: #{e.class}: #{e.message}")
    nil
  end

  private

  def encode(params)
    Base64.strict_encode64(params.to_json)
  end

  # Мережевий запит винесено окремо, щоб у тестах підмінити його відповіддю-зразком
  def post_api(data, signature)
    response = Net::HTTP.post_form(API_URL, data: data, signature: signature)
    raise "HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end
end
