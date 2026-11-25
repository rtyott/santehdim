# Власний код: перевірка працездатності для Render (healthCheckPath: /up)
require "test_helper"

class HealthCheckTest < ActionDispatch::IntegrationTest
  test "сторінка /up відповідає 200, коли застосунок працює" do
    get rails_health_check_path
    assert_response :success
  end
end
