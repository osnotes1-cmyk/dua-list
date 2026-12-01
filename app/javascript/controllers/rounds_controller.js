import { Controller } from "@hotwired/stimulus"

// Counts the seven rounds of tawaf or the seven laps of sa'i.
// The count is kept on the phone (localStorage), so it survives the screen
// locking, a reload, or no signal. Tawaf mode and the full-screen counter
// share the same tawaf count.
const TOTAL = 7
const STALE_AFTER_MS = 6 * 60 * 60 * 1000 // a new day's tawaf starts fresh
const DOUBLE_TAP_MS = 2000                 // a round takes minutes, so ignore a second tap this soon

export default class extends Controller {
  static targets = ["count", "label", "detail", "dots", "next", "minus", "plus", "reset", "kindButton"]
  static values = { kind: { type: String, default: "tawaf" }, keepAwake: Boolean }

  connect() {
    this.kind = this.read("rounds-kind") || this.kindValue
    if (this.hasKindButtonTarget === false) this.kind = this.kindValue
    this.load()
    this.render()
    if (this.keepAwakeValue) this.keepScreenOn()
  }

  disconnect() {
    this.releaseScreen()
  }

  // --- actions ---

  add() {
    if (this.state.count >= TOTAL) return
    if (Date.now() - (this.state.lastTap || 0) < DOUBLE_TAP_MS) return
    this.state.count++
    this.state.lastTap = Date.now()
    this.save()
    this.buzz(this.state.count === TOTAL ? [30, 60, 30] : 20)
    this.render()
  }

  subtract() {
    if (this.state.count <= 0) return
    this.state.count--
    this.state.lastTap = 0 // let them tap + again right away after fixing a mistake
    this.save()
    this.buzz(10)
    this.render()
  }

  reset() {
    // Two taps so a stray touch doesn't wipe the count
    if (!this.confirmingReset) {
      this.confirmingReset = true
      this.resetTarget.textContent = "Tap again to start over"
      clearTimeout(this.resetTimer)
      this.resetTimer = setTimeout(() => { this.confirmingReset = false; this.render() }, 3000)
      return
    }
    this.confirmingReset = false
    this.state = { count: 0, lastTap: 0 }
    this.save()
    this.render()
  }

  switchKind(event) {
    this.kind = event.currentTarget.dataset.kind
    this.write("rounds-kind", this.kind)
    this.load()
    this.render()
  }

  // --- private ---

  get key() { return `rounds:${this.kind}` }

  load() {
    const saved = this.read(this.key)
    const fresh = saved && saved.lastTap && Date.now() - saved.lastTap < STALE_AFTER_MS
    this.state = saved && (fresh || saved.count === 0) ? saved : { count: 0, lastTap: 0 }
  }

  save() {
    this.write(this.key, this.state)
  }

  render() {
    const n = this.state.count
    const finished = n >= TOTAL
    const sai = this.kind === "sai"
    const word = sai ? "Lap" : "Round"

    if (this.hasCountTarget) this.countTarget.textContent = finished ? TOTAL : n + 1
    if (this.hasLabelTarget) {
      this.labelTarget.textContent = finished
        ? (sai ? "Sa'i complete" : "Tawaf complete")
        : `${word} ${n + 1} of ${TOTAL}`
    }
    if (this.hasDetailTarget) {
      this.detailTarget.textContent = finished
        ? "Alhamdulillah"
        : sai
          ? (n % 2 === 0 ? "Safa → Marwah" : "Marwah → Safa")
          : (n === 0 ? "Start at the Black Stone" : `${n} done`)
    }
    if (this.hasDotsTarget) {
      this.dotsTarget.innerHTML = Array.from({ length: TOTAL }, (_, i) =>
        `<span class="${i < n ? "on" : ""}${i === n && !finished ? " now" : ""}"></span>`).join("")
      this.dotsTarget.setAttribute("aria-label", `${n} of ${TOTAL} done`)
    }
    if (this.hasNextTarget) {
      this.nextTarget.hidden = !finished
      this.nextTarget.querySelectorAll("[data-for]").forEach(el => { el.hidden = el.dataset.for !== this.kind })
    }
    if (this.hasPlusTarget) {
      this.plusTarget.disabled = finished
      this.plusTarget.setAttribute("aria-label", sai ? `Finished lap ${n + 1}` : `Finished round ${n + 1}`)
    }
    if (this.hasMinusTarget) this.minusTarget.disabled = n === 0
    if (this.hasResetTarget && !this.confirmingReset) this.resetTarget.textContent = "Start over"
    this.kindButtonTargets.forEach(b => b.setAttribute("aria-pressed", b.dataset.kind === this.kind))
  }

  buzz(pattern) {
    if (navigator.vibrate) navigator.vibrate(pattern)
  }

  async keepScreenOn() {
    if (!("wakeLock" in navigator)) return
    const request = async () => {
      try { this.wakeLock = await navigator.wakeLock.request("screen") } catch { /* not allowed right now */ }
    }
    this.onVisible = () => { if (document.visibilityState === "visible") request() }
    document.addEventListener("visibilitychange", this.onVisible)
    request()
  }

  releaseScreen() {
    if (this.onVisible) document.removeEventListener("visibilitychange", this.onVisible)
    this.wakeLock?.release?.()
  }

  read(key) {
    try { return JSON.parse(localStorage.getItem(key)) } catch { return null }
  }

  write(key, value) {
    try { localStorage.setItem(key, JSON.stringify(value)) } catch { /* private mode: count still works this visit */ }
  }
}
