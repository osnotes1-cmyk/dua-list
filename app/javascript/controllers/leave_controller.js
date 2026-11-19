import { Controller } from "@hotwired/stimulus"

// Switches the share page between leaving a dua and leaving a note.
export default class extends Controller {
  static targets = ["tab", "panel"]

  choose(event) {
    event.preventDefault()
    const mode = event.currentTarget.dataset.mode
    this.tabTargets.forEach(t => {
      const on = t.dataset.mode === mode
      t.classList.toggle("active", on)
      t.setAttribute("aria-selected", on)
    })
    this.panelTargets.forEach(p => (p.hidden = p.dataset.mode !== mode))
    this.panelTargets.find(p => !p.hidden)?.querySelector("textarea")?.focus()
  }
}
