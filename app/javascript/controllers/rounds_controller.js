import { Controller } from "@hotwired/stimulus"

// Counts the seven rounds of tawaf or the seven laps of sa'i.
// Used by the full-screen counter and inside tawaf mode; both share the count.
// The count lives on the phone (localStorage), so it survives the screen
// locking, a reload, or no signal.
//
// The root element gets data-rounds-kind ("tawaf" | "sai") and
// data-rounds-state ("counting" | "finished"), and the class "rounds-off"
// when the counter is hidden, so CSS can show the right pieces.
const TOTAL = 7
const STALE_AFTER_MS = 6 * 60 * 60 * 1000 // a new day's tawaf starts fresh
const DOUBLE_TAP_MS = 2000                 // a round takes minutes, so ignore a second tap this soon
const FLASH_MS = 1600

export default class extends Controller {
  static targets = ["count", "label", "detail", "dots", "minus", "plus", "plusText", "reset",
                    "kindButton", "badge", "flash", "flashTitle", "flashDetail"]
  static values = { kind: { type: String, default: "tawaf" }, keepAwake: Boolean, hideable: Boolean }

  connect() {
    this.kind = this.read("rounds-kind") || this.kindValue
    if (!this.hasKindButtonTarget) this.kind = this.kindValue
    this.hidden = this.hideableValue && this.read("rounds-hidden") === true
    this.load()
    this.render()
    if (this.keepAwakeValue) this.keepScreenOn()
  }

  disconnect() {
    this.releaseScreen()
    clearTimeout(this.flashTimer)
  }

  // --- actions ---

  add() {
    if (this.state.count >= TOTAL) return
    if (Date.now() - (this.state.lastTap || 0) < DOUBLE_TAP_MS) return
    this.state.count++
    this.state.lastTap = Date.now()
    this.save()
    this.buzz(this.state.count === TOTAL ? [30, 60, 30] : 25)
    this.render()
    this.flash()
  }

  subtract() {
    if (this.state.count <= 0) return
    this.state.count--
    this.state.lastTap = 0 // let them tap again right away after fixing a mistake
    this.save()
    this.buzz(10)
    this.render()
  }

  reset() {
    // Two taps so a stray touch doesn't wipe the count
    if (!this.confirmingReset) {
      this.confirmingReset = true
      this.resetTargets.forEach(b => { b.textContent = "Tap again to start over" })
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
    this.setKind(event.currentTarget.dataset.kind)
  }

  // "Start sa'i" after finishing tawaf
  startSai() {
    this.setKind("sai")
  }

  toggleHidden() {
    this.hidden = !this.hidden
    this.write("rounds-hidden", this.hidden)
    this.render()
  }

  // --- private ---

  setKind(kind) {
    this.kind = kind
    this.write("rounds-kind", kind)
    this.load()
    this.render()
  }

  get key() { return `rounds:${this.kind}` }

  load() {
    const saved = this.read(this.key)
    const fresh = saved && saved.lastTap && Date.now() - saved.lastTap < STALE_AFTER_MS
    this.state = saved && (fresh || saved.count === 0) ? saved : { count: 0, lastTap: 0 }
  }

  save() {
    this.write(this.key, this.state)
  }

  get sai() { return this.kind === "sai" }
  get word() { return this.sai ? "Lap" : "Round" }
  get finished() { return this.state.count >= TOTAL }

  // Where you are now, for the n-th lap of sa'i (0-based count of laps done)
  direction(n) { return n % 2 === 0 ? "Safa → Marwah" : "Marwah → Safa" }

  render() {
    const n = this.state.count
    const finished = this.finished
    const complete = this.sai ? "Sa'i complete" : "Tawaf complete"

    this.element.dataset.roundsKind = this.kind
    this.element.dataset.roundsState = finished ? "finished" : "counting"
    this.element.classList.toggle("rounds-off", this.hidden)

    this.countTargets.forEach(el => { el.textContent = finished ? TOTAL : n + 1 })
    this.labelTargets.forEach(el => { el.textContent = finished ? complete : `${this.word} ${n + 1} of ${TOTAL}` })
    this.badgeTargets.forEach(el => { el.textContent = finished ? `${this.sai ? "Sa'i" : "Tawaf"} ✓` : `${this.word} ${n + 1}/${TOTAL}` })
    this.detailTargets.forEach(el => {
      el.textContent = finished ? "Alhamdulillah"
        : this.sai ? this.direction(n)
        : (n === 0 ? "Start at the Black Stone" : `${n} done`)
    })
    this.plusTextTargets.forEach(el => {
      el.textContent = this.sai ? `Reached ${n % 2 === 0 ? "Marwah" : "Safa"}` : `Finished round ${n + 1}`
    })
    this.dotsTargets.forEach(el => {
      el.innerHTML = Array.from({ length: TOTAL }, (_, i) =>
        `<span class="${i < n ? "on" : ""}${i === n && !finished ? " now" : ""}"></span>`).join("")
      el.setAttribute("aria-label", `${n} of ${TOTAL} done`)
    })
    this.plusTargets.forEach(b => {
      b.disabled = finished
      b.setAttribute("aria-label", this.sai ? `Finished lap ${n + 1}` : `Finished round ${n + 1}`)
    })
    this.minusTargets.forEach(b => { b.disabled = n === 0 })
    if (!this.confirmingReset) this.resetTargets.forEach(b => { b.textContent = "Start over" })
    this.kindButtonTargets.forEach(b => b.setAttribute("aria-pressed", b.dataset.kind === this.kind))
  }

  // A moment you can't miss: the new round, and what to say now
  flash() {
    if (!this.hasFlashTarget) return
    const n = this.state.count
    let title, detail
    if (this.finished) {
      title = this.sai ? "Sa'i complete" : "Tawaf complete"
      detail = "Alhamdulillah"
    } else if (this.sai) {
      title = `Lap ${n + 1} of ${TOTAL}`
      detail = `On ${n % 2 === 0 ? "Safa" : "Marwah"}: face the Ka'bah, Allāhu akbar ×3, then make dua`
    } else {
      title = `Round ${n + 1} of ${TOTAL}`
      detail = "At the Black Stone: Bismillāh, Allāhu akbar"
    }
    this.flashTitleTarget.textContent = title
    this.flashDetailTarget.textContent = detail
    this.flashTarget.classList.add("show")
    clearTimeout(this.flashTimer)
    this.flashTimer = setTimeout(() => this.flashTarget.classList.remove("show"), FLASH_MS)
  }

  hideFlash() {
    clearTimeout(this.flashTimer)
    this.flashTarget.classList.remove("show")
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
    try { localStorage.setItem(key, JSON.stringify(value)) } catch { /* private mode: still works this visit */ }
  }
}
