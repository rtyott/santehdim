# Власний код: тести інтеграції з LiqPay — параметри, підпис, запит статусу (без мережі)
require "test_helper"

class LiqpayTest < ActiveSupport::TestCase
  # Клієнт, у якого запит до API LiqPay замінено готовою відповіддю
  class OfflineLiqpay < Liqpay
    attr_reader :sent

    def initialize(response)
      super(public_key: "sandbox_pub", private_key: "sandbox_priv", sandbox: true)
      @response = response
    end

    private

    def post_api(data, signature)
      @sent = { data: data, signature: signature }
      @response
    end
  end

  setup do
    @liqpay = Liqpay.new(public_key: "sandbox_pub", private_key: "sandbox_priv", sandbox: true)
    @payment = orders(:online_unpaid).payments.create!(provider: "liqpay", amount: 1890)
  end

  test "параметри оплати закодовані в base64 JSON" do
    checkout = @liqpay.checkout_params(@payment, result_url: "https://shop.test/result", server_url: "https://shop.test/cb")
    params = @liqpay.decode(checkout[:data])

    assert_equal 3, params["version"]
    assert_equal "pay", params["action"]
    assert_equal "sandbox_pub", params["public_key"]
    assert_equal 1890.0, params["amount"]
    assert_equal "UAH", params["currency"]
    assert_equal @payment.reference, params["order_id"]
    assert_equal 1, params["sandbox"]
    assert_equal "https://shop.test/cb", params["server_url"]
  end

  test "підпис: base64(sha1(private_key + data + private_key))" do
    data = Base64.strict_encode64({ a: 1 }.to_json)
    expected = Base64.strict_encode64(Digest::SHA1.digest("sandbox_priv#{data}sandbox_priv"))
    assert_equal expected, @liqpay.sign(data)
  end

  test "перевірка підпису callback" do
    data = Base64.strict_encode64({ status: "success" }.to_json)
    assert @liqpay.valid_signature?(data, @liqpay.sign(data))
    assert_not @liqpay.valid_signature?(data, "підроблений")
    assert_not @liqpay.valid_signature?(data, Liqpay.new(public_key: "x", private_key: "інший", sandbox: true).sign(data))
    assert_not @liqpay.valid_signature?(nil, nil)
  end

  test "запит статусу платежу" do
    liqpay = OfflineLiqpay.new({ status: "success", order_id: @payment.reference }.to_json)
    assert_equal "success", liqpay.status(@payment.reference)["status"]

    sent = liqpay.decode(liqpay.sent[:data])
    assert_equal "status", sent["action"]
    assert_equal liqpay.sign(liqpay.sent[:data]), liqpay.sent[:signature]
  end

  test "збій мережі під час запиту статусу не ламає сторінку" do
    assert_nil OfflineLiqpay.new("не JSON").status(@payment.reference)
  end

  test "без ключів LiqPay вмикається тестовий шлюз (не в продакшені)" do
    assert_not Liqpay.configured?
    assert_equal "test", PaymentGateway.provider
    Liqpay.default = @liqpay
    assert_equal "liqpay", PaymentGateway.provider
  end
end
