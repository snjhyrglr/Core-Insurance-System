import { Controller } from "@hotwired/stimulus"
import { get } from "@rails/request.js"

// Connects to data-controller="benefit"
export default class extends Controller {
  static targets = ["benSelect", "prem", "mainCheck", "hib"]
  connect() {
    console.log("connected")
    let ben_id = this.benSelectTarget.selectedOptions[0].value
    console.log(ben_id + "*")

     // for Life Benefit 
     if (ben_id == "1") { 
      this.premTarget.hidden = false
    } else {
      this.premTarget.hidden = true
    }

    // for HIB Benefit 
    if (ben_id == "11" || ben_id == "12" || ben_id == "18") {
      this.hibTarget.hidden = false
    } else {
      this.hibTarget.hidden = true
    }

  }

  toggleTargets2(event) {
    let ben_id = event.target.value;
    console.log(ben_id + "^")

    // for Life Benefit 
    if (ben_id == "1") { 
      this.premTarget.hidden = false
    } else {
      this.premTarget.hidden = true
    }

    // for HIB Benefit 
    if (ben_id == "11" || ben_id == "12" || ben_id == "18") {
      this.hibTarget.hidden = false
    } else {
      this.hibTarget.hidden = true
    }
  }
  
  toggleCheck(event){
    let check_value = event.target.checked;
    console.log(check_value)

    if (check_value == true) {
      this.premTarget.hidden = false
    } else {
      this.premTarget.hidden = true
    }
  }

};
