import { Controller } from "@hotwired/stimulus"
import { get } from "@rails/request.js"

export default class extends Controller {
  static targets = ["effectivityDate", "expiryDate", "terms"]

  connect() {
    this.calculateMonths();
  }

  calculateMonths() {
    let startDate = this.effectivityDateTarget.value;
    let endDate = this.expiryDateTarget.value;
    
    if(startDate && endDate) {
      let start = new Date(startDate);
      let end = new Date(endDate);
      
      let months = (end.getFullYear() - start.getFullYear()) * 12 + (end.getMonth() - start.getMonth());

      if ((end.getDate() - start.getDate()) >= 15) {
        months += 1;
      }
      this.termsTarget.value = months;
    } 
  }
}