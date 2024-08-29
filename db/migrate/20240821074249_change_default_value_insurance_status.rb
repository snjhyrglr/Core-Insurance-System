class ChangeDefaultValueInsuranceStatus < ActiveRecord::Migration[7.0]
  def change
    change_column_default :batches, :insurance_status, from: 3, to: 5 #from for_review to encoded
    #Ex:- change_column("admin_users", "email", :string, :limit =>25)
  end
end
