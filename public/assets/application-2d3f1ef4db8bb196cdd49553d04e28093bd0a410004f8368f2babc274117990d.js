import { Turbo } from "@hotwired/turbo-rails"
import "controllers"
import "@popperjs/core"
import "bootstrap"
import "@nathanvda/cocoon"
import "chartkick"
import "Chart.bundle"
import "./channels"
import 'datatables.net'

Turbo.session.drive = true

document.addEventListener("turbo:load", function () {

  // Initialize Bootstrap tooltips
  var tooltipTriggerList = [].slice.call(
    document.querySelectorAll('[data-bs-toggle="tooltip"]')
  );
  
  var tooltipList = tooltipTriggerList.map(function (tooltipTriggerEl) {
    return new bootstrap.Tooltip(tooltipTriggerEl);
  });

  // Initialize Bootstrap toasts
  var toastEle = document.getElementById('notificationToast')

  if (toastEle) {
    var toast = new bootstrap.Toast(toastEle)
    toast.show()
  }
});
