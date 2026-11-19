import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "output"]
  static values = { max: Number }

  connect() { this.update() }

  update() {
    const words = this.inputTarget.value.trim().split(/\s+/).filter(Boolean).length
    this.outputTarget.textContent = `${words} / ${this.maxValue} words`
    this.outputTarget.classList.toggle("over", words > this.maxValue)
  }
}
