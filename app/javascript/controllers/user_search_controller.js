import { Controller } from "@hotwired/stimulus"

// Suggests users (and, for invitees, your teams) while typing in the invitee or
// administrator field. Picking one fills in their email, phone or team name;
// the form's Add button then adds them.
// Typing an address or number by hand still works.
export default class extends Controller {
  static targets = [ "input", "results" ]
  static values = { url: String }

  disconnect() {
    clearTimeout(this.timer)
  }

  search() {
    clearTimeout(this.timer)
    const query = this.inputTarget.value.trim()

    if (query.length < 2) return this.hide()

    this.timer = setTimeout(() => this.fetchResults(query), 200)
  }

  async fetchResults(query) {
    const response = await fetch(`${this.urlValue}?${new URLSearchParams({ q: query })}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok || this.inputTarget.value.trim() !== query) return

    this.show(await response.json())
  }

  show(users) {
    this.resultsTarget.replaceChildren(...users.map((user) => this.option(user)))
    this.resultsTarget.hidden = users.length === 0
    this.inputTarget.setAttribute("aria-expanded", String(users.length > 0))
  }

  option(user) {
    const item = document.createElement("button")
    item.type = "button"
    item.setAttribute("role", "option")
    item.className = "list-group-item list-group-item-action"
    item.dataset.contact = this.contactFor(user)

    const title = document.createElement("strong")
    title.textContent = user.team || user.name || user.username || user.email || user.phone
    item.append(title)

    const detail = user.team
      ? `Team · ${user.size} ${user.size === 1 ? "person" : "people"}`
      : [ user.username && `@${user.username}`, user.email, user.phone ].filter(Boolean).join(" · ")
    const small = document.createElement("small")
    small.className = "d-block text-body-secondary"
    small.textContent = detail
    item.append(small)

    item.addEventListener("click", () => this.choose(item))
    return item
  }

  // Add by phone when that's what was searched for or all we have, else by email.
  contactFor(user) {
    if (user.team) return user.team

    const searchedForPhone = /^[\d\s\-().]+$/.test(this.inputTarget.value.trim())
    return (searchedForPhone && user.phone) || user.email || user.phone
  }

  choose(item) {
    this.inputTarget.value = item.dataset.contact
    this.hide()
    this.inputTarget.focus()
  }

  keydown(event) {
    const items = [ ...this.resultsTarget.children ]
    if (this.resultsTarget.hidden || items.length === 0) return

    const current = items.findIndex((item) => item.classList.contains("active"))

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      const next = items[(current + step + items.length) % items.length]
      items.forEach((item) => item.classList.toggle("active", item === next))
    } else if (event.key === "Enter" && current >= 0) {
      event.preventDefault()
      this.choose(items[current])
    } else if (event.key === "Escape") {
      this.hide()
    }
  }

  hide() {
    this.resultsTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
  }

  // Closes the list when focus or a click lands outside this field.
  clickOutside(event) {
    if (!this.element.contains(event.target)) this.hide()
  }
}
