require "net/http"

# Власний код: клієнт API «Нової пошти» — пошук міст і відділень для форми оформлення замовлення (FR-072)
module NovaPoshta
  class Client
    ENDPOINT = URI("https://api.novaposhta.ua/v2.0/json/")
    CACHE_TTL = 12.hours

    def initialize(api_key: nil, cache: Rails.cache)
      @api_key = api_key.to_s
      @cache = cache
    end

    # Міста за початком назви: [{ ref:, name:, area: }]
    def cities(query)
      query = query.to_s.strip
      return [] if query.length < 2

      cached("cities/#{query.downcase}") do
        call("getCities", FindByString: query, Limit: 20).map do |city|
          { ref: city["Ref"], name: city["Description"], area: city["AreaDescription"] }
        end
      end
    end

    # Відділення і поштомати міста, за бажанням — з пошуком за номером чи вулицею: [{ ref:, name: }]
    def warehouses(city_ref, query = nil)
      return [] if city_ref.blank?

      props = { CityRef: city_ref, Limit: 50 }
      props[:FindByString] = query.strip if query.present?
      cached("warehouses/#{city_ref}/#{query.to_s.strip.downcase}") do
        call("getWarehouses", props).map { |warehouse| { ref: warehouse["Ref"], name: warehouse["Description"] } }
      end
    end

    private

    # Успішні відповіді кешуються, щоб не звертатися до API на кожну натиснуту клавішу
    def cached(key)
      full_key = "nova_poshta/#{key}"
      hit = @cache.read(full_key)
      return hit if hit

      result = yield
      @cache.write(full_key, result, expires_in: CACHE_TTL) if result.any?
      result
    end

    # Будь-яка помилка (мережа, ключ, формат) дає порожній список — оформлення замовлення не ламається
    def call(method, properties)
      body = { apiKey: @api_key, modelName: "Address", calledMethod: method, methodProperties: properties }
      json = JSON.parse(post(body.to_json))
      json["success"] ? Array(json["data"]) : []
    rescue StandardError => e
      Rails.logger.warn("[NovaPoshta] #{method}: #{e.class}: #{e.message}")
      []
    end

    # Мережевий запит винесено в окремий метод, щоб у тестах підмінити його відповіддю-зразком
    def post(body)
      http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
      http.use_ssl = true
      http.open_timeout = 3
      http.read_timeout = 5
      response = http.post(ENDPOINT.path, body, "Content-Type" => "application/json")
      raise "HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      response.body
    end
  end
end
