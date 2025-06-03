// app/javascript/controllers/report_progress_controller.js
import { Controller } from "@hotwired/stimulus"
import consumer from "../channels/consumer"

export default class extends Controller {
  static targets = ["progressBar", "percentage", "status"]
  
  connect() {
    if (this.subscription) return // ✅ Prevent duplicate subscriptions
    const controller = this;

    this.jobId = this.element.dataset.jobId
    this.reportId = this.element.dataset.reportId
    
    // Connect to ActionCable
    this.subscription = consumer.subscriptions.create({
      channel: "JobStatusChannel",
      job_id: this.jobId
    }, {
      received(data) {
        controller.updateProgress(data.progress)
      }
    })
    
    // Fallback polling
    this.interval = setInterval(() => {
      this.checkProgress()
    }, 2000)
  }
  
  disconnect() {
    clearInterval(this.interval)
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }
  
  checkProgress() {
    fetch(`/reports/${this.reportId}/status`)
      .then(response => response.json())
      .then(data => {
        this.updateProgress(data.progress)
        console.log(data)
        if (data.status === 'completed' || data.status === 'failed') {
          clearInterval(this.interval)
          
          if (data.status === 'completed') {
            this.updateProgressBar()
            
            // this.notifyCompletion()
          }
        }
      })
  }
  
  updateProgress(progress) {
    this.progressBarTarget.style.width = `${progress}%`
    // this.percentageTarget.textContent = ``
  }

  updateProgressBar() {
    const progress_div = document.getElementById(`progress_${this.reportId}`)
    const report_link = document.getElementById(`link_${this.reportId}`)
    const status_elem = document.getElementById(`status_${this.reportId}`)
    
    status_elem.textContent = "Completed"
    progress_div.remove()
    report_link.classList.remove('hidden')
  }
  
  
  // notifyCompletion() {
  //   // Show notification to user
  //   const notification = new Notification("Report Ready", {
  //     body: "Your report is ready for download!"
  //   })
    
  //   // You could also use browser notifications or a toast
  //   const toast = document.createElement('div')
  //   toast.className = 'toast toast-success'
  //   toast.textContent = 'Report ready! Click to download.'
  //   toast.addEventListener('click', () => {
  //     window.location.href = `/reports/${this.reportId}/download`
  //   })
    
  //   document.body.appendChild(toast)
  //   setTimeout(() => {
  //     toast.remove()
  //   }, 5000)
  // }
};
