// app/javascript/controllers/report_progress_controller.js
import { Controller } from "@hotwired/stimulus"
import consumer from "../channels/consumer"

export default class extends Controller {
  static targets = ["progressBar", "percentage"]
  
  connect() {
    this.jobId = this.element.dataset.jobId
    this.reportId = this.element.dataset.reportId
    
    // Connect to ActionCable
    this.subscription = consumer.subscriptions.create({
      channel: "JobStatusChannel",
      job_id: this.jobId
    }, {
      received(data) {
        this.updateProgress(data.progress)
        
        if (data.status === 'completed') {
          this.notifyCompletion(data.download_url)
        }
      }
    })
    
    // Fallback polling
    this.interval = setInterval(() => {
      this.checkProgress()
    }, 5000)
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
            this.notifyCompletion()
          }
        }
      })
  }
  
  updateProgress(progress) {
    this.progressBarTarget.style.width = `${progress}%`
    this.percentageTarget.textContent = `${progress}%`
  }
  
  notifyCompletion() {
    // Show notification to user
    const notification = new Notification("Report Ready", {
      body: "Your report is ready for download!"
    })
    
    // You could also use browser notifications or a toast
    const toast = document.createElement('div')
    toast.className = 'toast toast-success'
    toast.textContent = 'Report ready! Click to download.'
    toast.addEventListener('click', () => {
      window.location.href = `/reports/${this.reportId}/download`
    })
    
    document.body.appendChild(toast)
    setTimeout(() => {
      toast.remove()
    }, 5000)
  }
}