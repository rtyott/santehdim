// Власний код: підказки міст і відділень «Нової пошти» під час введення (FR-072).
// Дані приходять із нашого сервера (/delivery/cities, /delivery/warehouses), який звертається до API.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "city", "cityRef", "cityList", "warehouse", "warehouseRef", "warehouseList" ]
  static values = { citiesUrl: String, warehousesUrl: String }

  connect() {
    this.cities = []
    this.warehouses = []
  }

  // Введення назви міста: чекаємо паузу 300 мс і запитуємо підказки
  searchCities() {
    this.cityRefTarget.value = ""
    this.pickCity()
    clearTimeout(this.cityTimer)
    const query = this.cityTarget.value.trim()
    if (query.length < 2) return

    this.cityTimer = setTimeout(async () => {
      this.cities = await this.fetchJson(this.citiesUrlValue, { q: query })
      this.fill(this.cityListTarget, this.cities.map((city) => this.cityLabel(city)))
    }, 300)
  }

  // Місто обрано зі списку — запам'ятовуємо його ідентифікатор і завантажуємо відділення
  pickCity() {
    const city = this.cities.find((item) => this.cityLabel(item) === this.cityTarget.value)
    if (!city || city.ref === this.cityRefTarget.value) return

    this.cityRefTarget.value = city.ref
    this.warehouseTarget.value = ""
    this.warehouseRefTarget.value = ""
    this.loadWarehouses()
  }

  async loadWarehouses() {
    if (!this.cityRefTarget.value) return
    this.warehouses = await this.fetchJson(this.warehousesUrlValue, { city_ref: this.cityRefTarget.value })
    this.fill(this.warehouseListTarget, this.warehouses.map((warehouse) => warehouse.name))
  }

  // У великих містах сотні відділень — шукаємо за номером чи вулицею
  searchWarehouses() {
    this.warehouseRefTarget.value = ""
    this.pickWarehouse()
    clearTimeout(this.warehouseTimer)
    const query = this.warehouseTarget.value.trim()
    if (!this.cityRefTarget.value || query.length < 1) return

    this.warehouseTimer = setTimeout(async () => {
      this.warehouses = await this.fetchJson(this.warehousesUrlValue, { city_ref: this.cityRefTarget.value, q: query })
      this.fill(this.warehouseListTarget, this.warehouses.map((warehouse) => warehouse.name))
    }, 300)
  }

  pickWarehouse() {
    const warehouse = this.warehouses.find((item) => item.name === this.warehouseTarget.value)
    if (warehouse) this.warehouseRefTarget.value = warehouse.ref
  }

  cityLabel(city) {
    return city.area ? `${city.name} (${city.area} обл.)` : city.name
  }

  fill(list, labels) {
    list.replaceChildren(...labels.map((label) => {
      const option = document.createElement("option")
      option.value = label
      return option
    }))
  }

  // Помилка мережі не заважає оформленню: поля залишаються звичайними текстовими
  async fetchJson(url, params) {
    try {
      const response = await fetch(`${url}?${new URLSearchParams(params)}`, { headers: { Accept: "application/json" } })
      return response.ok ? await response.json() : []
    } catch {
      return []
    }
  }
}
