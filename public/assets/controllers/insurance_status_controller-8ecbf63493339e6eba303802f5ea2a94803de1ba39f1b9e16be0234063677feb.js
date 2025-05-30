import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["select"];

  update() {
    const status = this.selectTarget.value;
    
    fetch(`/agents/lppi_group_remits/filter?insurance_status=${status}`, {
      method: "GET", // Change to GET since Pagy links use GET
      headers: {
        "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content,
      }
    })
    .then(response => response.text())
    .then(html => {
      document.getElementById("lppi-group-remits-table").innerHTML = html;
    })
    .catch(error => console.error("Error:", error));
  }
};
