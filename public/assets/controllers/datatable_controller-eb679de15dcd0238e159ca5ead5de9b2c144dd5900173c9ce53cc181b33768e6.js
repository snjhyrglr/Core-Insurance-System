import { Controller } from "@hotwired/stimulus";
import $ from "jquery";
import "datatables.net";

// Connects to data-controller="datatable"
export default class extends Controller {
  static targets = ["table"];

  connect() {
    if (!$.fn.dataTable.isDataTable(this.tableTarget)) {
      this.dataTable = $(this.tableTarget).DataTable(this.dataTableOptions);
      $(this.tableTarget).on("init.dt", this.init.bind(this));
    }
  }

  disconnect() {
    if ($.fn.dataTable.isDataTable(this.tableTarget)) {
      // this.dataTable.destroy();
    }
    // this.element.remove();
  }

  manipulateData(data) {
    return data;
  }

  get source() {
    return this.data.get("source");
  }

  get dataTableOptions() {
    return {
      serverSide: true,
      ajax: {
        url: this.source, // The URL is set in the HTML data attribute
        data: this.manipulateData.bind(this),
      },
      pageLength: this.pageLength,
      order: this.order,
      searching: this.searching,
      columns: this.columns,
      language: { searchPlaceholder: this.searchPlaceholder },
    };
  }

  get pageLength() {
    return 10;
  }

  get order() {
    return [[0, "asc"]];
  }

  get searching() {
    return true;
  }

  get columns() {
    return [];
  }

  get searchPlaceholder() {
    return "Search...";
  }
};
