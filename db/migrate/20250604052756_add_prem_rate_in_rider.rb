class AddPremRateInRider < ActiveRecord::Migration[7.0]
  def change
    add_column :loan_insurance_riders, :annual_prem_rate, :decimal, precision: 10, scale: 4
    add_column :loan_insurance_riders, :monthly_prem_rate, :decimal, precision: 10, scale: 4
    add_column :loan_insurance_riders, :coop_sf, :decimal, precision: 10, scale: 4
    add_column :loan_insurance_riders, :agent_sf, :decimal, precision: 10, scale: 4
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
