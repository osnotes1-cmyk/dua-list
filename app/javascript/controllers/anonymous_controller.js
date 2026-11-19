import { Controller } from "@hotwired/stimulus"

// Hides the name field when someone chooses to send anonymously.
export default class extends Controller {
  static targets = ["toggle", "name"]

  connect() { this.update() }

  update() {
    const anon = this.toggleTarget.checked
    this.nameTarget.hidden = anon
    const input = this.nameTarget.querySelector("input")
    if (input) input.disabled = anon
  }
}
