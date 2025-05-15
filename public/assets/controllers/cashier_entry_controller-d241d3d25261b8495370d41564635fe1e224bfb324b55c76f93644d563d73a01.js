import { Controller } from "@hotwired/stimulus"
import { post } from "@rails/request.js"

export default class extends Controller {
	static targets = ['coopBranchSelect', 'planSelect', 'radioBtns']

	setSelectOptions(event) {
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
			this.updateSelectOptions(data.branches, this.coopBranchSelectTarget)
			this.updateSelectOptions(data.plans, this.planSelectTarget)
			this.enableRadioBtns(data.plans)
		})
		.catch(error => console.error('Error:', error))
	}

	updateSelectOptions(data, selectElement) {
		if (data.length > 0) {
			// Enable the select and update options
			selectElement.disabled = false
			selectElement.innerHTML = ""  // Clear previous options

			this.addDefaultOption(selectElement)
			// Populate the dropdown with the fetched branches
			this.populateOptions(data, selectElement)
		} else {
			// Disable the branch select and clear options
			selectElement.disabled = true
			selectElement.innerHTML = ""
		}
	}

	addDefaultOption(selectElement) {
		const targetName = selectElement.getAttribute('data-cashier-entry-target')
		const defaultOption = document.createElement('option')
		defaultOption.value = ""
		defaultOption.textContent = `Select ${this.formatTargetName(targetName)}`
		selectElement.appendChild(defaultOption)
	}

	enableRadioBtns(data) {
		const radioBtns = this.radioBtnsTargets

		radioBtns.forEach(radioBtn => {
			console.log(data.length)
			if (data.length > 0) {
				radioBtn.disabled = false
			} else {
				radioBtn.disabled = true
				radioBtn.checked = false
			}
		})
	}

	populateOptions(data, selectElement) {
		data.forEach(datum => {
			const option = document.createElement('option')
			option.value = datum.id
			option.textContent = datum.name
			selectElement.appendChild(option)
		})
	}

	formatTargetName(targetName) {
		return targetName
			.replace('Select', '')           // Remove the word "Select"
			.replace(/([A-Z])/g, ' $1')      // Add space before each uppercase letter
			.trim()                           // Remove leading and trailing whitespace
			.replace(/^\w/, c => c.toUpperCase()) // Capitalize the first letter
	}
}
;
