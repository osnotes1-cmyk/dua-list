import { Controller } from "@hotwired/stimulus"

// Tawaf mode: one dua at a time, built to survive bad signal at the Haram.
// Taps on "Made this dua" are saved on the phone first, then sent to the
// server whenever there's a connection. Nothing is lost if you go offline.
export default class extends Controller {
  static targets = ["card", "counter", "bar", "done", "actions", "status"]
  static values = { list: String, total: Number }

  connect() {
    this.queueKey = `tawaf-queue:${this.listValue}`
    this.doneKey  = `tawaf-done:${this.listValue}`
    this.order = this.cardTargets.map(c => c.dataset.id)

    // Drop anything already marked on this phone (e.g. page reloaded from offline cache)
    const doneIds = new Set(this.read(this.doneKey))
    this.order = this.order.filter(id => !doneIds.has(id))
    this.completed = this.totalValue - this.order.length

    if (this.read("tawaf-size") === "large") this.element.classList.add("large")
    this.applySize()

    this.onOnline = () => this.flush()
    window.addEventListener("online", this.onOnline)
    this.render()
    this.flush()
  }

  disconnect() {
    window.removeEventListener("online", this.onOnline)
  }

  done() {
    const id = this.order.shift()
    if (!id) return
    const card = this.cardFor(id)
    this.write(this.queueKey, [...this.read(this.queueKey), { id, url: card.dataset.url }])
    this.write(this.doneKey, [...this.read(this.doneKey), id])
    this.completed++
    if (navigator.vibrate) navigator.vibrate(15)
    this.render()
    this.flush()
  }

  skip() {
    if (this.order.length < 2) return
    this.order.push(this.order.shift())
    this.render()
  }

  toggleSize() {
    const large = this.read("tawaf-size") !== "large"
    this.write("tawaf-size", large ? "large" : "normal")
    this.applySize()
  }

  // --- private ---

  render() {
    this.cardTargets.forEach(c => c.classList.toggle("current", c.dataset.id === this.order[0]))
    const finished = this.order.length === 0
    this.doneTarget.classList.toggle("show", finished)
    this.actionsTarget.hidden = finished
    this.counterTarget.textContent = finished ? "Duas done" : `Dua ${this.completed + 1} of ${this.totalValue}`
    const pct = this.totalValue ? Math.round((this.completed / this.totalValue) * 100) : 100
    this.barTarget.style.width = `${pct}%`
  }

  async flush() {
    if (this.flushing) return
    let queue = this.read(this.queueKey)
    if (queue.length === 0) return this.setStatus("")
    if (!navigator.onLine) return this.setStatus(`Saved on your phone · ${queue.length} will sync when you're back online`)

    this.flushing = true
    this.setStatus("Syncing…")
    for (const item of [...queue]) {
      try {
        const res = await fetch(item.url, {
          method: "PATCH",
          headers: { "Accept": "application/json", "X-CSRF-Token": this.csrf },
          credentials: "same-origin"
        })
        // 404 means it was deleted on the server; nothing left to sync either way
        if (res.ok || res.status === 404) {
          queue = queue.filter(q => q.id !== item.id)
          this.write(this.queueKey, queue)
        } else break
      } catch {
        break // still offline / flaky — try again later
      }
    }
    this.flushing = false
    this.setStatus(queue.length ? `Saved on your phone · ${queue.length} waiting to sync` : "All synced ✓")
    if (queue.length) setTimeout(() => this.flush(), 15000)
  }

  applySize() {
    const large = this.read("tawaf-size") === "large"
    this.element.querySelectorAll(".tawaf-text").forEach(t => (t.style.fontSize = large ? "2.4rem" : ""))
  }

  cardFor(id) { return this.cardTargets.find(c => c.dataset.id === id) }
  setStatus(text) { this.statusTarget.textContent = text }
  get csrf() { return document.querySelector("meta[name=csrf-token]")?.content }

  read(key) {
    try { return JSON.parse(localStorage.getItem(key)) ?? [] } catch { return [] }
  }
  write(key, value) {
    try { localStorage.setItem(key, JSON.stringify(value)) } catch {}
  }
}
