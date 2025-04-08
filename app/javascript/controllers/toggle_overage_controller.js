import { Controller } from "@hotwired/stimulus"
import { get } from "@rails/request.js"

export default class extends Controller {
  static targets = ['overAge', 'overagediv', 'rate', 'comm']

  connect() {
    console.log("connected to toggle-overage")
    let overage_val = this.overAgeTarget.checked

    if (overage_val == true) {
      this.overagedivTarget.hidden = false
    } else { 
      this.overagedivTarget.hidden = true
     }
  }

  toggleTargets(event) {
    let overage_val = event.target.checked

    if (overage_val == true) {
      this.overagedivTarget.hidden = false
    } else { 
      this.overagedivTarget.hidden = true
     }

  }

  updateComm(event) {
    let prem_rate = this.rateTarget.value
    
    fetch(`/lppi_rate_matrices/selected_comm?rate=${prem_rate}&target=commission-value`)
    console.log(prem_rate)
  }
}