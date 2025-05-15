import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["submit"]

  connect() {
    this.toggleSubmitButton()
  }

  toggleSubmitButton() {
    const checkboxes = this.element.querySelectorAll('input[type="checkbox"][name="entry_ids[]"]:checked')
    this.submitTarget.disabled = checkboxes.length === 0
  }

  checkboxChanged() {
    this.toggleSubmitButton()
  }
};
