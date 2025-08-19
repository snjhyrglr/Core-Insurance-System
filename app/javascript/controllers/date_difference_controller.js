import { Controller } from "@hotwired/stimulus"
// import { get } from "@rails/request.js"

export default class extends Controller {
  static targets = ["effectivityDate", "expiryDate", "terms", "grace_period"]

  connect() {
    this.calculateMonths();
    console.log('connected to date difference controller')
  }

  calculateMonths() {
    let startDate = this.effectivityDateTarget.value;
    let endDate = this.expiryDateTarget.value;
    
    if(startDate && endDate) {
      let start = new Date(startDate);
      let end = new Date(endDate);
      
      // Use the improved computeTerms method
      // const months = this.computeTerms(end, start);
      const diffInTime = end - start;
      const diffInDays = diffInTime / (1000 * 60 * 60 * 24);

      const months = diffInDays / (365/12);
      console.log(months)
      // const months = this.computeTerms(end, start);
      this.termsTarget.value = Math.round(months);
    } 
  }

  computeTerms(expiryDate, effectivityDate) {
    // Calculate base months difference
    let months = (expiryDate.getFullYear() - effectivityDate.getFullYear()) * 12 + 
                (expiryDate.getMonth() - effectivityDate.getMonth());
    let gp_value = this.grace_periodTarget.value;
    
    // Find the anniversary day (handling month length differences)
    const lastDayOfExpiryMonth = new Date(expiryDate.getFullYear(), expiryDate.getMonth() + 1, 0).getDate();
    const anniversaryDay = Math.min(effectivityDate.getDate(), lastDayOfExpiryMonth);
    
    // Create month anniversary date
    const monthAnniversary = new Date(expiryDate.getFullYear(), expiryDate.getMonth(), anniversaryDay);
    
    // Calculate leftover days
    let leftoverDays;
    if (expiryDate < monthAnniversary) {
      months -= 1;
      // Create previous month's anniversary
      const prevMonthAnniversary = new Date(monthAnniversary);
      prevMonthAnniversary.setMonth(prevMonthAnniversary.getMonth() - 1);
      leftoverDays = Math.floor((expiryDate - prevMonthAnniversary) / (1000 * 60 * 60 * 24));
    } else {
      leftoverDays = Math.floor((expiryDate - monthAnniversary) / (1000 * 60 * 60 * 24));
    }
    
    // Add a month if 15+ days leftover
    if (gp_value == "true") {
      if (leftoverDays >= 30) {
        months += 1;
      }
    } 
    else {
      if (leftoverDays >= 15) {
        months += 1;
      }
    }
    // if (leftoverDays >= 30 && gp_value == "true") {
    //   months += 1;
    // } else if (leftoverDays >= 15) {
    //   months += 1;
    // }
    
    // console.log(leftoverDays);
    // console.log(gp_value == "true");
    return months;
  }
}