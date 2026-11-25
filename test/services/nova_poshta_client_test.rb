# Власний код: тести клієнта API «Нової пошти» без звернень до мережі
require "test_helper"

class NovaPoshtaClientTest < ActiveSupport::TestCase
  # Клієнт, у якого мережевий запит замінено готовою відповіддю; запам'ятовує, що надсилалося
  class OfflineClient < NovaPoshta::Client
    attr_reader :requests

    def initialize(response)
      super(api_key: "test-key", cache: ActiveSupport::Cache::NullStore.new)
      @response = response
      @requests = []
    end

    private

    def post(body)
      @requests << JSON.parse(body)
      raise @response if @response.is_a?(Exception)

      @response
    end
  end

  CITIES = { success: true, data: [
    { "Ref" => "db5c88e0-391c-11dd-90d9-001a92567626", "Description" => "Івано-Франківськ", "AreaDescription" => "Івано-Франківська" }
  ] }.to_json

  WAREHOUSES = { success: true, data: [
    { "Ref" => "wh-1", "Description" => "Відділення №1: вул. Галицька, 112" },
    { "Ref" => "wh-5", "Description" => "Відділення №5 (до 30 кг): вул. Василіянок, 48" }
  ] }.to_json

  test "пошук міст повертає назву, область та ідентифікатор" do
    client = OfflineClient.new(CITIES)
    cities = client.cities("Івано")

    assert_equal [ { ref: "db5c88e0-391c-11dd-90d9-001a92567626", name: "Івано-Франківськ", area: "Івано-Франківська" } ], cities
    request = client.requests.first
    assert_equal "test-key", request["apiKey"]
    assert_equal "getCities", request["calledMethod"]
    assert_equal "Івано", request["methodProperties"]["FindByString"]
  end

  test "надто короткий запит міста не надсилається" do
    client = OfflineClient.new(CITIES)
    assert_empty client.cities("І")
    assert_empty client.requests
  end

  test "відділення міста з пошуком за номером" do
    client = OfflineClient.new(WAREHOUSES)
    warehouses = client.warehouses("db5c88e0", "5")

    assert_equal 2, warehouses.size
    assert_equal({ ref: "wh-5", name: "Відділення №5 (до 30 кг): вул. Василіянок, 48" }, warehouses.last)
    assert_equal "getWarehouses", client.requests.first["calledMethod"]
    assert_equal "db5c88e0", client.requests.first["methodProperties"]["CityRef"]
    assert_equal "5", client.requests.first["methodProperties"]["FindByString"]
  end

  test "без міста відділення не запитуються" do
    client = OfflineClient.new(WAREHOUSES)
    assert_empty client.warehouses("")
    assert_empty client.requests
  end

  test "помилка API (success: false) дає порожній список" do
    client = OfflineClient.new({ success: false, errors: [ "API key expired" ], data: [] }.to_json)
    assert_empty client.cities("Київ")
  end

  test "збій мережі не ламає оформлення — повертається порожній список" do
    client = OfflineClient.new(Timeout::Error.new("timeout"))
    assert_empty client.cities("Київ")
  end
end
