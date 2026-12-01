import { Controller } from "@hotwired/stimulus"

// A small checklist remembered on this phone (nothing is sent to the server).
// Folds itself away once everything is ticked.
export default class extends Controller {
  static targets = ["item", "progress"]
  static values = { key: String }

  connect() {
    const done = new Set(this.read())
    this.itemTargets.forEach(box => { box.checked = done.has(box.dataset.key) })
    this.render()
    if (this.allDone) this.element.open = false
  }

  toggle() {
    this.write(this.itemTargets.filter(b => b.checked).map(b => b.dataset.key))
    this.render()
  }

  get allDone() { return this.itemTargets.every(b => b.checked) }

  render() {
    const n = this.itemTargets.filter(b => b.checked).length
    if (this.hasProgressTarget) this.progressTarget.textContent = this.allDone ? "All set ✓" : `${n} of ${this.itemTargets.length}`
  }

  read() {
    try { return JSON.parse(localStorage.getItem(this.keyValue)) || [] } catch { return [] }
  }

  write(keys) {
    try { localStorage.setItem(this.keyValue, JSON.stringify(keys)) } catch { /* private mode */ }
  }
}
