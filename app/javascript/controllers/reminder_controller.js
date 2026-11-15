import { Controller } from "@hotwired/stimulus"

// Enables the reminder interval fields only while "repeat" is ticked.
export default class extends Controller {
  static targets = [ "toggle", "field" ]

  connect() {
    this.update()
  }

  update() {
    this.fieldTargets.forEach((field) => field.disabled = !this.toggleTarget.checked)
  }
}
