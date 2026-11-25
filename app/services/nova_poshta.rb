# Власний код: доступ до API «Нової пошти» (FR-072).
# Ключ береться з credentials (nova_poshta: api_key: ...) або зі змінної середовища NOVA_POSHTA_API_KEY.
# Без ключа довідники міст і відділень, як правило, теж відповідають; якщо ні — форма працює як звичайні поля.
module NovaPoshta
  class << self
    attr_writer :client # у тестах сюди підставляється тестовий клієнт без мережі

    def client
      @client ||= Client.new(api_key: Rails.application.credentials.dig(:nova_poshta, :api_key) ||
                                      ENV["NOVA_POSHTA_API_KEY"])
    end
  end
end
