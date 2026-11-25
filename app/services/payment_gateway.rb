# Власний код: вибір платіжного шлюзу (FR-080).
# Є ключі LiqPay — оплата через LiqPay; немає — тестовий шлюз (лише в розробці
# або з PAYMENT_TEST_MODE=1), щоб показати весь процес без справжньої платіжної системи.
module PaymentGateway
  class << self
    attr_writer :test_mode # у тестах можна вимкнути тестовий шлюз

    def provider
      return "liqpay" if Liqpay.configured?
      return "test" if test_mode?

      nil
    end

    def test_mode?
      return @test_mode unless @test_mode.nil?

      !Rails.env.production? || ENV["PAYMENT_TEST_MODE"] == "1"
    end
  end
end
