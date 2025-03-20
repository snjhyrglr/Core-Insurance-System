import "jquery"
import { Turbo } from "@hotwired/turbo-rails"
import "@popperjs/core"
import 'bootstrap'
import "controllers"
import * as bootstrap from "bootstrap"
import "@hotwired/turbo-rails"
import "controllers"
import "@nathanvda/cocoon"
import "chartkick"
import "Chart.bundle"
import "./channels"
import 'datatables.net'
import {TabulatorFull as Tabulator} from 'tabulator-tables';

Turbo.session.drive = true
window.bootstrap = bootstrap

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

Turbo.StreamActions.redirect_to = function () {
  const url = this.getAttribute('url') || '/'
  Turbo.visit(url)
}
