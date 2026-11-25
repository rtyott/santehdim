// Власний код: оформлення замовлення — показ потрібних полів адреси і перерахунок суми
// при виборі способу доставки (FR-070, FR-071). Остаточну суму все одно рахує сервер.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "method", "cityField", "warehouseField", "addressField", "pickupNote", "deliveryCost", "total" ]
  static values = { goods: Number } // сума товарів зі знижкою

  connect() {
    this.update()
  }

  update() {
    const selected = this.methodTargets.find((radio) => radio.checked)
    const kind = selected ? selected.dataset.kind : null

    this.toggle(this.cityFieldTargets, kind === "nova_poshta" || kind === "courier")
    this.toggle(this.warehouseFieldTargets, kind === "nova_poshta")
    this.toggle(this.addressFieldTargets, kind === "courier")
    this.toggle(this.pickupNoteTargets, kind === "pickup")

    const cost = selected ? parseFloat(selected.dataset.cost) : 0
    if (this.hasDeliveryCostTarget) this.deliveryCostTarget.textContent = cost === 0 ? "безкоштовно" : this.money(cost)
    if (this.hasTotalTarget) this.totalTarget.textContent = this.money(this.goodsValue + cost)
  }

  toggle(elements, visible) {
    elements.forEach((element) => { element.hidden = !visible })
  }

  money(value) {
    const number = new Intl.NumberFormat("uk-UA", { minimumFractionDigits: 2, maximumFractionDigits: 2 }).format(value)
    return `${number} грн`
  }
}
