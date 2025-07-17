import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="treasury-reports"
export default class extends Controller {
  static targets = ["reportSelect", "bankSelection", "bankSelect", "agentSelection", "agentSelect", "planSelection", "planSelect", "downloadBtn", "dateFrom", "dateTo", "withLedgerEntriesSelection", "withLedgerEntriesCheckbox", "productCategorySelection", "productCategoryRadio"]
  static values = { baseUrl: String }

  connect() {
    this.reportTypeChanged()
  }

  reportTypeChanged() {
    const reportType = this.reportSelectTarget.value
    const bankSelection = this.bankSelectionTarget
    const downloadBtn = this.downloadBtnTarget

    // Show/hide bank and agent selection based on report type
    if (reportType === "bank_deposit") {
      bankSelection.style.display = "block"
    } else {
      bankSelection.style.display = "none"
    }
    if (reportType === "collection_per_agent") {
      this.agentSelectionTarget.style.display = "block"
    } else {
      this.agentSelectionTarget.style.display = "none"
    }
    if (reportType === "collection_per_plan") {
      this.planSelectionTarget.style.display = "block"
    } else {
      this.planSelectionTarget.style.display = "none"
    }
    // Show/hide product category selection for Collections Report
    if (reportType === "collection_index") {
      this.productCategorySelectionTarget.style.display = "block"
    } else {
      this.productCategorySelectionTarget.style.display = "none"
    }
    // Show/hide product category selection for Collections and Receivables Reports
    if (["collection_index", "receivables", "production_report"].includes(reportType)) {
      this.productCategorySelectionTarget.style.display = "block"
      // Hide 'all' radio for production_report
      const allRadio = this.productCategoryRadioTargets.find(radio => radio.value === 'all')
      if (allRadio) {
        if (reportType === 'production_report') {
          allRadio.parentElement.style.display = 'none'
          // If 'all' is selected, switch to 'life' by default
          if (allRadio.checked) {
            const lifeRadio = this.productCategoryRadioTargets.find(radio => radio.value === 'life')
            if (lifeRadio) lifeRadio.checked = true
          }
        } else {
          allRadio.parentElement.style.display = ''
        }
      }
    } else {
      this.productCategorySelectionTarget.style.display = "none"
    }
    // Show/hide 'With Ledger Entries' checkbox for Collection and Receivables Reports
    if (reportType === "collection_index" || reportType === "receivables") {
      this.withLedgerEntriesSelectionTarget.style.display = "block"
    } else {
      this.withLedgerEntriesSelectionTarget.style.display = "none"
    }

    // Enable/disable download button based on report type
    if (reportType && reportType !== "") {
      downloadBtn.disabled = false
      downloadBtn.className = "btn btn-success"
    } else {
      downloadBtn.disabled = true
      downloadBtn.className = "btn btn-outline-secondary"
    }
  }

  downloadExcel() {
    const reportType = this.reportSelectTarget.value
    const dateFrom = this.dateFromTarget.value
    const dateTo = this.dateToTarget.value

    if (!reportType || reportType === "") {
      alert("Please select a report type first")
      return
    }

    let url = ""
    const params = new URLSearchParams({
      format: "xlsx",
      date_from: dateFrom,
      date_to: dateTo
    })

    switch (reportType) {
      case "bank_deposit":
        const bankId = this.bankSelectTarget.value
        if (!bankId || bankId === "") {
          alert("Please select a bank first")
          return
        }
        url = `/treasury/reports/${bankId}/bank_deposit?${params}`
        break
      case "deposits_summary":
        url = `/treasury/reports/deposits_summary?${params}`
        break
      case "collection_index":
        const withLedgerEntries = this.withLedgerEntriesCheckboxTarget.checked ? '1' : '0'
        const productCategory = this.getSelectedProductCategory()
        url = `/treasury/reports/collection_index?${params}&with_ledger_entries=${withLedgerEntries}`
        if (productCategory && productCategory !== 'all') {
          url += `&product_category=${encodeURIComponent(productCategory)}`
        }
        break
      case "collection_per_agent":
        const agentId = this.agentSelectTarget.value
        if (!agentId) {
          alert("Agent is required for this report.")
          return
        }
        url = `/treasury/reports/collection_per_agent?agent_id=${encodeURIComponent(agentId)}&${params}`
        break
      case "receivables":
        const withLedgerEntriesReceivables = this.withLedgerEntriesCheckboxTarget.checked ? '1' : '0'
        const productCategoryReceivables = this.getSelectedProductCategory()
        url = `/treasury/reports/receivables?${params}&with_ledger_entries=${withLedgerEntriesReceivables}`
        if (productCategoryReceivables && productCategoryReceivables !== 'all') {
          url += `&product_category=${encodeURIComponent(productCategoryReceivables)}`
        }
        break
      case "aged_receivables":
        url = `/treasury/reports/aged_receivables?${params}`
        break
      case "cancelled_checks":
        url = `/treasury/reports/cancelled_checks?${params}`
        break
      case "cancelled_receipts":
        url = `/treasury/reports/cancelled_receipts?${params}`
        break
      case "cancelled_invoices":
        url = `/treasury/reports/cancelled_invoices?${params}`
        break
      case "collection_per_plan":
        const planId = this.planSelectTarget.value
        if (!planId) {
          alert("Plan is required for this report.")
          return
        }
        url = `/treasury/reports/collection_per_plan?plan_id=${encodeURIComponent(planId)}&${params}`
        break
      case "production_report":
        const productCategoryProduction = this.getSelectedProductCategory()
        url = `/treasury/reports/production_report?${params}`
        if (productCategoryProduction && productCategoryProduction !== 'all') {
          url += `&product_category=${encodeURIComponent(productCategoryProduction)}`
        }
        break
      default:
        alert("Unknown report type")
        return
    }

    window.open(url, "_blank")
  }

  // Private methods
  generateReportUrl(reportType, isDownload = false) {
    const dateFrom = this.dateFromTarget.value
    const dateTo = this.dateToTarget.value
    
    let url = `/treasury/reports/${reportType}`
    const params = new URLSearchParams()
    
    if (dateFrom) params.append('date_from', dateFrom)
    if (dateTo) params.append('date_to', dateTo)
    if (isDownload) params.append('format', 'xlsx')
    
    if (params.toString()) {
      url += '?' + params.toString()
    }
    
    return url
  }

  toggleButtonClass(button, isEnabled) {
    if (isEnabled) {
      button.classList.remove('btn-outline-secondary')
      button.classList.add(button.dataset.enabledClass || 'btn-success')
    } else {
      button.classList.remove(button.dataset.enabledClass || 'btn-success')
      button.classList.add('btn-outline-secondary')
    }
  }

  // Helper method to get selected product category from radio buttons
  getSelectedProductCategory() {
    const selectedRadio = this.productCategoryRadioTargets.find(radio => radio.checked)
    return selectedRadio ? selectedRadio.value : null
  }
} 