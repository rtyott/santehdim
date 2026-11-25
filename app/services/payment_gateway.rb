# Власний код: навчальний платіжний шлюз (FR-080).
# Справжня платіжна система не підключена: оплату карткою імітує тестовий шлюз.
# Він увімкнений у розробці й тестах, а в продакшні — лише зі змінною PAYMENT_TEST_MODE=1.
module PaymentGateway
  PROVIDER = "test".freeze

  class << self
    attr_writer :test_mode # у тестах можна вимкнути тестовий шлюз

    def provider
      PROVIDER if test_mode?
    end

    def test_mode?
      return @test_mode unless @test_mode.nil?

      !Rails.env.production? || ENV["PAYMENT_TEST_MODE"] == "1"
    end
  end
end
