import $ from "jquery";
window.$ = window.jQuery = $;

import 'datatables.net'
import {TabulatorFull as Tabulator} from 'tabulator-tables';

import { Turbo } from "@hotwired/turbo-rails";
import "@popperjs/core";
import "bootstrap";
import "controllers";
import * as bootstrap from "bootstrap";
import "@hotwired/turbo-rails";
import "@nathanvda/cocoon";
import "chartkick";
import "Chart.bundle";
import "./channels";
// import "./src/jquery"; // You might not need this if jQuery is already imported

Turbo.session.drive = true;
window.bootstrap = bootstrap;

document.addEventListener("turbo:load", function () {
  // Initialize Bootstrap tooltips
  var tooltipTriggerList = [].slice.call(
    document.querySelectorAll('[data-bs-toggle="tooltip"]')
  );

  var tooltipList = tooltipTriggerList.map(function (tooltipTriggerEl) {
    return new bootstrap.Tooltip(tooltipTriggerEl);
  });

  // Initialize Bootstrap toasts
  var toastEle = document.getElementById("notificationToast");

  if (toastEle) {
    var toast = new bootstrap.Toast(toastEle);
    toast.show();
  }
});

Turbo.StreamActions.redirect_to = function () {
  const url = this.getAttribute("url") || "/";
  Turbo.visit(url);
};

document.addEventListener("turbo:load", function () {
  console.log("Turbo Loaded");
  console.log("jQuery Check:", typeof jQuery);
  console.log("DataTable Check:", typeof $.fn.dataTable);
});
