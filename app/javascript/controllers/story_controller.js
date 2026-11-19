import { Controller } from "@hotwired/stimulus"

// Long stories start collapsed so the dua form stays close to the top.
export default class extends Controller {
  static targets = ["body", "toggle"]

  connect() {
    this.bodyTarget.classList.add("clamped")
    if (this.bodyTarget.scrollHeight > this.bodyTarget.clientHeight + 10) {
      this.toggleTarget.hidden = false
    } else {
      this.bodyTarget.classList.remove("clamped")
    }
  }

  toggle() {
    const clamped = this.bodyTarget.classList.toggle("clamped")
    this.toggleTarget.textContent = clamped ? "Read more" : "Show less"
  }
}
