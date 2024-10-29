class AddReprocessColumnsInProcessCoverage < ActiveRecord::Migration[7.0]
  def change
    add_column :process_coverages, :reprocess_date, :date
    add_column :process_coverages, :reprocess_status, :integer
    remove_column :process_coverages, :und_route
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
