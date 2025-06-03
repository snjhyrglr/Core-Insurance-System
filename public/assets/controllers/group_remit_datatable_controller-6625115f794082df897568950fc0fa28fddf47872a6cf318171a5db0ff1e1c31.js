import { Controller } from "@hotwired/stimulus"
import Datatable from "./datatable_controller";


export default class extends Datatable {
/*
  static get targets() {
    return ['filter', 'search']
  }



below commented code will use if we ware using our custom filter in datatable
currently connect method is creating select2 and manipulateData is used to
create query params to send that will be used in user_datatable.rb's method
that is
def get_raw_records
User.all
end
connect() {
  super.connect()
  $(this.filterTargets).on('select2:select select2:unselect', this.filterSelected.bind(this))
}

filterSelected(_event) {
  this.dataTable.draw()
}

manipulateData(data) {
  this.filterTargets.map((filter) => {
    data[filter.name] = $(filter).val()
  })
  return data
}

 */
  connect() {

  super.connect();
  
  this.dataTable.on('init', () => {
    this.dataTable.order([5, 'desc']).draw();

    document.getElementById("filter").addEventListener("click", () => {
      this.dataTable.ajax.reload();
    });
  });

  document.querySelectorAll(".status-filter").forEach(link => {
    link.addEventListener("click", (event) => {
      event.preventDefault();
      document.getElementById("selected_status").value = event.target.dataset.status;
      this.dataTable.ajax.reload();
    });
  });
}

 manipulateData(data) {
    data.start_date = document.getElementById("start_date").value;
    data.end_date = document.getElementById("end_date").value;
    data.status = document.getElementById("selected_status").value; // Include status in request

    return data;
  }
  //blow funcation will map the value in columns of datatables that will automatically past in the body of table <tbody></tbody> in 1-section
  //or this is the order of the columns in the table

  get columns () {
    return [
      // { data: 'id', visible: false },
      { data: "name" },
      { data: "cooperative_name" },
      { data: "premium", render: $.fn.dataTable.render.number(",", ".", 2, "₱") },
      { data: "status" },
      { data: "member_count" },
      { data: "processed_at" },
      {data: "or_date"}
    ]
  }


  
}

;
