import { Controller } from "@hotwired/stimulus"

// The To field of the message form. It starts as "All". Typing filters the
// invitees and the "Not responded" group, and picking one adds it as a chip;
// once anything is picked, only those get the message. Removing every chip goes
// back to All.
export default class extends Controller {
  static targets = [ "input", "results", "chips", "option" ]

  static ALL = "All"

  // Selects "All" on focus so typing replaces it.
  focus() {
    if (this.chosen.length === 0 && this.isAll) {
      this.inputTarget.select()
    } else {
      this.filter()
    }
  }

  // Typing clears the "pick someone" error, which focusing must leave alone:
  // showing that error is what focuses the field.
  search() {
    this.inputTarget.setCustomValidity("")
    this.filter()
  }

  filter() {
    const query = this.inputTarget.value.trim().toLowerCase()

    if (this.chosen.length === 0 && this.isAll) return this.hide()

    let shown = 0
    for (const option of this.optionTargets) {
      const match = !option.dataset.chosen && option.dataset.search.includes(query)
      option.hidden = !match
      option.classList.remove("active")
      if (match) shown++
    }
    this.resultsTarget.hidden = shown === 0
    this.inputTarget.setAttribute("aria-expanded", String(shown > 0))
  }

  // Clicking a suggestion would otherwise take focus from the field first.
  keepFocus(event) {
    event.preventDefault()
  }

  pick(event) {
    this.choose(event.currentTarget)
  }

  choose(option) {
    option.dataset.chosen = "true"
    option.hidden = true

    const chip = document.createElement("span")
    chip.className = "badge text-bg-primary d-inline-flex align-items-center gap-2 fw-normal"
    chip.append(option.dataset.name)

    const field = document.createElement("input")
    field.type = "hidden"
    field.name = option.dataset.group ? "groups[]" : "invitation_ids[]"
    field.value = option.dataset.group || option.dataset.id
    chip.append(field)

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "btn-close btn-close-white"
    remove.style.fontSize = "0.6em"
    remove.setAttribute("aria-label", `Remove ${option.dataset.name}`)
    remove.addEventListener("click", () => this.unchoose(chip, option))
    chip.append(remove)

    this.chipsTarget.append(chip)
    this.inputTarget.value = ""
    this.inputTarget.placeholder = "Add someone else"
    this.inputTarget.setCustomValidity("")
    this.hide()
    this.inputTarget.focus()
  }

  unchoose(chip, option) {
    chip.remove()
    delete option.dataset.chosen
    if (this.chosen.length === 0) {
      this.inputTarget.placeholder = ""
      if (this.inputTarget.value.trim() === "") this.inputTarget.value = this.constructor.ALL
    }
    this.inputTarget.focus()
  }

  keydown(event) {
    const visible = this.optionTargets.filter((option) => !option.hidden)
    const current = visible.findIndex((option) => option.classList.contains("active"))

    if (event.key === "Enter") {
      // Enter picks a person; it never sends the message from this field.
      event.preventDefault()
      if (!this.resultsTarget.hidden && visible.length) this.choose(visible[Math.max(current, 0)])
    } else if ((event.key === "ArrowDown" || event.key === "ArrowUp") && !this.resultsTarget.hidden && visible.length) {
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      const next = visible[(current + step + visible.length) % visible.length]
      visible.forEach((option) => option.classList.toggle("active", option === next))
      next.scrollIntoView({ block: "nearest" })
    } else if (event.key === "Escape") {
      this.hide()
    } else if (event.key === "Backspace" && this.inputTarget.value === "" && this.chosen.length) {
      this.chosen.at(-1).querySelector("button").click()
    }
  }

  // Closes the list once focus leaves the field, and puts All back if the
  // field was left empty with nobody picked.
  leave() {
    setTimeout(() => {
      if (this.inputTarget.parentElement.contains(document.activeElement) || this.chipsTarget.contains(document.activeElement)) return

      this.hide()
      if (this.chosen.length === 0 && this.inputTarget.value.trim() === "") this.inputTarget.value = this.constructor.ALL
    }, 100)
  }

  // Text typed without picking anyone would otherwise be read as All.
  validate(event) {
    if (this.chosen.length > 0 || this.isAll || this.inputTarget.value.trim() === "") return

    event.preventDefault()
    event.stopImmediatePropagation()
    this.inputTarget.setCustomValidity("Pick someone from the list, or type All.")
    this.inputTarget.reportValidity()
  }

  hide() {
    this.resultsTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
  }

  get chosen() {
    return [ ...this.chipsTarget.children ]
  }

  get isAll() {
    return this.inputTarget.value.trim().toLowerCase() === this.constructor.ALL.toLowerCase()
  }
}
