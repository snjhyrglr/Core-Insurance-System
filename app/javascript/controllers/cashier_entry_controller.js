import { Controller } from "@hotwired/stimulus"
import { post } from "@rails/request.js"

export default class extends Controller {
	static targets = ['coopBranchSelect', 'planSelect']

	setCoopBranches(event) {
		let global_id = event.target.value

    // Fetch the branches for the selected cooperative
		post(`/treasury/cashier_entries/get_coop_branch_and_plan`, {
			body: JSON.stringify({ gid: global_id }),
			headers: { 
				"Content-Type": "application/json", 
				"Accept": "application/json",
				"X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content 
			}
		})
		.then(response => response.json)
		.then(data => {
			if (data.branches.length > 0) {
				// Enable the branch select and update options
				this.coopBranchSelectTarget.disabled = false
				this.coopBranchSelectTarget.innerHTML = ""  // Clear previous options

				// Add a default option
				const defaultOption = document.createElement('option')
				defaultOption.value = ""
				defaultOption.textContent = "Select Coop Branch"
				this.coopBranchSelectTarget.appendChild(defaultOption)

				// Populate the dropdown with the fetched branches
				data.branches.forEach(branch => {
					const option = document.createElement('option')
					option.value = branch.id
					option.textContent = branch.name
					this.coopBranchSelectTarget.appendChild(option)
				})
			} else {
				// Disable the branch select and clear options
				this.coopBranchSelectTarget.disabled = true
				this.coopBranchSelectTarget.innerHTML = ""
			}

			if (data.plans.length > 0) {
				// Enable the branch select and update options
				this.planSelectTarget.disabled = false
				this.planSelectTarget.innerHTML = ""  // Clear previous options

				// Add a default option
				const defaultOption = document.createElement('option')
				defaultOption.value = ""
				defaultOption.textContent = "Select Plan"
				this.planSelectTarget.appendChild(defaultOption)

				// Populate the dropdown with the fetched branches
				data.plans.forEach(plan => {
					const option = document.createElement('option')
					option.value = plan.id
					option.textContent = plan.name
					this.planSelectTarget.appendChild(option)
				})
			} else {
				// Disable the select and clear options
				this.planSelectTarget.disabled = true
				this.planSelectTarget.innerHTML = ""
			}
		})
		.catch(error => console.error('Error:', error));
	}
}

