import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="checkbox-select-all-dup"
export default class extends Controller {
  static targets = ["parent2", "child2"]
  connect() {
    console.log("Connected to checkbox controller 2")
    this.parent2Target.checked = false
    this.child2Targets.map(x => x.checked = false)

    // this.loadCheckedStateFromLocalStorage()    
  }

  toggleChildren2() {
    const label = this.element.querySelector('label[for="' + this.parent2Target.id + '"]')
    console.log("toggleChildren2 connected")
    if (this.parent2Target.checked) {
      this.child2Targets.map(x => x.checked = true)
      label.innerText = 'Unselect All';
    } else {
      this.child2Targets.map(x => x.checked = false)
      label.innerText = 'Select All';
    }

  }

  toggleParent2() {
    if (this.child2Targets.map(x => x.checked).includes(false)) {
      this.parent2Target.checked = false
    } else {
      this.parent2Target.checked = true
    }
  }

};
