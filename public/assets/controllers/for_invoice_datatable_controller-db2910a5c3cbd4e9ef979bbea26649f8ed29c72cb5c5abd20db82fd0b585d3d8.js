import { Controller } from "@hotwired/stimulus"
import Datatable from "./datatable_controller";

// Connects to data-controller="users-datatable"
export default class extends Datatable {

  connect() {
    super.connect();
  
    this.dataTable.on("init", () => {
      this.dataTable.order([1, "desc"]).draw();
      
      document.getElementById("filter").addEventListener("click", () => {
        this.dataTable.ajax.reload();
      });
  
    });
  }
  
  manipulateData(data) {
    data.start_date = document.getElementById("start_date").value;
    data.end_date = document.getElementById("end_date").value;
    return data;
  }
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

manipulateData(data) {
  data.start_date = document.getElementById("start_date").value;
  data.end_date = document.getElementById("end_date").value;
  return data;
}


 */

  //blow funcation will map the value in columns of datatables that will automatically past in the body of table <tbody></tbody> in 1-section
  //or this is the order of the columns in the table
  get columns () {
    return [
     
      {data: 'remittance_name'},
      { data: 'created_at' },
      { data: 'cooperative_name'},
      {data: "premium"},
      { data: 'processor_name'}
    ]
  }
  
};
