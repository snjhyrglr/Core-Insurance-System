import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["grossAmount", "fees", "netAmount"]

  compute() {
    const grossAmount = parseFloat(this.grossAmountTarget.value) || 0
    const fees = this.feesTargets.reduce((sum, element) => sum + (parseFloat(element.value) || 0), 0)
    
    // Calculate net amount (gross - fees)
    this.netAmountTarget.value = (grossAmount - fees).toFixed(2)
  }
};
