class ChangeScaleOfPremium < ActiveRecord::Migration[7.0]
  def change
    change_column :loan_insurance_batches, :coop_sf_amount, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :agent_sf_amount, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :system_premium, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :premium, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :premium_due, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :unused, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :adjusted_prem, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :adjusted_unuse, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :adjusted_coop_sf, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :adjusted_agent_sf, :decimal, precision: 15, scale: 4
    change_column :loan_insurance_batches, :adjusted_premium_due, :decimal, precision: 15, scale: 4
    #Ex:- change_column("admin_users", "email", :string, :limit =>25)
  end
end
