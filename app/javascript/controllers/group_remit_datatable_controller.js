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
  this.options.searching = false; // Ensure it's disabled before initialization
  super.connect();
  
  this.dataTable.on('init', () => {
    this.dataTable.order([5, 'desc']).draw();
    console.log(this.dataTable.settings()[0].oInit);

    document.querySelectorAll(".dt-search").forEach(el => el.remove());
    document.querySelectorAll(".dataTables_filter").forEach(el => el.remove());

  });
}

  


  //blow funcation will map the value in columns of datatables that will automatically past in the body of table <tbody></tbody> in 1-section
  //or this is the order of the columns in the table
  get options() {
    return {
      paging: true, // Keep other settings explicit
      ordering: true,
      info: true,
      searching: false, // Ensure search box is disabled
      order: [[5, "desc"]],
      columns: this.columns
    };
  }
  

  get columns () {
    return [
      // { data: 'id', visible: false },
      { data: "name" },
      { data: "cooperative_name" },
      { data: "premium" },
      { data: "status" },
      { data: "member_count" },
      { data: "processed_at" }
    ]
  }

  
}


