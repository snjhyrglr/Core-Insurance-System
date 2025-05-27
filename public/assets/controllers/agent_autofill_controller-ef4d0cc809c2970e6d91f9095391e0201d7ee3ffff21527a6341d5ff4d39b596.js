// app/javascript/controllers/agent_autofill_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["firstName", "middleName", "lastName", "birthdate", "mobileNumber"]

  fillFields(event) {
    const agentId = event.target.value;

    if (agentId) {
      fetch(`/agents/${agentId}.json`)
        .then(response => response.json())
        .then(agent => {
          this.firstNameTarget.value = agent.first_name || '';
          this.middleNameTarget.value = agent.middle_name || '';
          this.lastNameTarget.value = agent.last_name || '';
          this.birthdateTarget.value = agent.birthdate || '';
          this.mobileNumberTarget.value = agent.mobile_number || '';
        })
        .catch(error => {
          console.error('Error fetching agent details:', error);
        });
    } else {
      this.firstNameTarget.value = '';
      this.middleNameTarget.value = '';
      this.lastNameTarget.value = '';
      this.birthdateTarget.value = '';
      this.mobileNumberTarget.value = '';
    }
  }
};
