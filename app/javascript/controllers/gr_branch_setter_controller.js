import { Controller } from "@hotwired/stimulus"

export default class extends Controller {

  connect() {
    console.log("gr-branch-setter connected")
  }
  setBranch(event) {
    let branch_id = event.target.selectedOptions[0].value
    let branch_input = document.getElementById("coop_branch_id")
    console.log(branch_id)
    branch_input.value = branch_id
  }

  setAnniversary(event) {
    let anniv_id = event.target.selectedOptions[0].value
    let anniv_input = document.getElementById("anniversary_id")

    anniv_input.value = anniv_id
  }
}
