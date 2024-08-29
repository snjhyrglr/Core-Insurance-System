class AddOverUnderPaymentToLppi < ActiveRecord::Migration[7.0]
  def change
    add_column :loan_insurance_batches, :payment_category, :integer, default: 0
    add_column :batches, :payment_category, :integer, default: 0
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
