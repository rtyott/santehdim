// Власний код: автоформатування терміну дії картки у вигляді ММ/РР.
// Користувач вводить лише цифри, а скісна риска підставляється автоматично.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  format(event) {
    const deleting = (event.inputType || "").startsWith("delete")
    let digits = this.element.value.replace(/\D/g, "")

    // Місяць 2–9 одразу доповнюємо нулем: «4» → «04/»
    if (digits.length === 1 && digits > "1") digits = `0${digits}`
    digits = digits.slice(0, 4)

    if (digits.length > 2) {
      this.element.value = `${digits.slice(0, 2)}/${digits.slice(2)}`
    } else if (digits.length === 2 && !deleting) {
      this.element.value = `${digits}/`
    } else {
      this.element.value = digits
    }
  }
}
