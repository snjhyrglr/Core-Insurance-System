import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="toggler"
export default class extends Controller {
  // static targets = ["container"]

  toggle(event) {
    this.element.classList.toggle("visible")

    // const isChecked = event.target.checked

    // if (isChecked) {
    //   // this.containerTarget.classList.remove("hidden")
    //   this.element.classList.add("visible")
    // } else {
    //   // this.containerTarget.classList.add("hidden")
    //   this.element.classList.remove("visible")
    // }
  }
}
;
