ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...

    # Власний код: тести не залежать від ключів LiqPay на комп'ютері розробника —
    # за замовчуванням діє тестовий шлюз; тести LiqPay підставляють свій клієнт
    setup do
      Liqpay.default = nil
      PaymentGateway.test_mode = nil
    end
  end
end

# Власний код: вхід під тестовим користувачем в інтеграційних тестах
# (у всіх фікстур users.yml пароль password123)
module SignInHelper
  def sign_in_as(user, password: "password123")
    post login_path, params: { email: user.email, password: password }
  end
end

class ActionDispatch::IntegrationTest
  include SignInHelper
end
