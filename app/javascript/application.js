import "jquery"
import { Turbo } from "@hotwired/turbo-rails"
import "@popperjs/core"
import 'bootstrap';
import "controllers"
import * as bootstrap from "bootstrap"
import "@hotwired/turbo-rails"
import "controllers"
import "@nathanvda/cocoon"
import "chartkick"
import "Chart.bundle"
import "./channels"
import 'datatables.net'


Turbo.session.drive = true
window.bootstrap = bootstrap

document.addEventListener("turbo:load", function () {

  // initialize bs tooltip
  var tooltipTriggerList = [].slice.call(
    document.querySelectorAll('[data-bs-toggle="tooltip"]')
  );
  
  var tooltipList = tooltipTriggerList.map(function (tooltipTriggerEl) {
    return new bootstrap.Tooltip(tooltipTriggerEl);
  });

  // initialize bs toast
  var toastEle = document.getElementById('notificationToast')

  if (toastEle) {
    var toast = new bootstrap.Toast(toastEle)
    toast.show()
  }
});
