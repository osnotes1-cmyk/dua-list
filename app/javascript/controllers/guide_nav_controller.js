import { Controller } from "@hotwired/stimulus"

// Highlights the section you're reading in the duas guide's section links,
// and keeps that link in view when the links are a sideways-scrolling bar.
export default class extends Controller {
  static targets = ["nav", "link"]

  connect() {
    this.sections = this.linkTargets
      .map(link => document.getElementById(link.hash.slice(1)))
      .filter(Boolean)
    this.onScroll = () => {
      if (this.ticking) return
      this.ticking = true
      requestAnimationFrame(() => { this.ticking = false; this.update() })
    }
    window.addEventListener("scroll", this.onScroll, { passive: true })
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.onScroll)
  }

  update() {
    // The current section is the last one whose top has passed a line a third of the way down the screen
    const line = window.innerHeight / 3
    let current = this.sections[0]
    for (const section of this.sections) {
      if (section.getBoundingClientRect().top <= line) current = section
    }
    // At the very bottom, the last section is current even if it's short
    if (window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 4) {
      current = this.sections[this.sections.length - 1]
    }
    if (!current || current.id === this.currentId) return
    this.currentId = current.id

    this.linkTargets.forEach(link => {
      const active = link.hash === `#${current.id}`
      if (active) {
        link.setAttribute("aria-current", "true")
        this.keepInView(link)
      } else {
        link.removeAttribute("aria-current")
      }
    })
  }

  keepInView(link) {
    const nav = this.navTarget
    if (nav.scrollWidth <= nav.clientWidth) return
    const left = link.offsetLeft - (nav.clientWidth - link.offsetWidth) / 2
    nav.scrollTo({ left, behavior: "smooth" })
  }
}
