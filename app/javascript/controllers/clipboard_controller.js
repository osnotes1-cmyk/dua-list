import { Controller } from "@hotwired/stimulus"

// Copies the share link and briefly confirms on the button.
export default class extends Controller {
  static targets = ["source", "button"]

  async copy() {
    const text = this.sourceTarget.value
    try {
      await navigator.clipboard.writeText(text)
    } catch {
      this.sourceTarget.select()
      document.execCommand("copy")
    }
    const original = this.buttonTarget.textContent
    this.buttonTarget.textContent = "Copied ✓"
    setTimeout(() => (this.buttonTarget.textContent = original), 1800)
  }
}
