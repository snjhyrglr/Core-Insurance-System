class AddedGracePeriodToLppi < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :grace_period, :boolean, default: false
    add_column :loan_insurance_batches, :grace_period, :boolean, default: false
    add_column :loan_insurance_batches, :grace_period_prem, :decimal, precision: 16, scale: 2, default: 0
    add_column :loan_insurance_rates, :grace_period_rate, :decimal, precision: 10, scale: 2, default: 0
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
