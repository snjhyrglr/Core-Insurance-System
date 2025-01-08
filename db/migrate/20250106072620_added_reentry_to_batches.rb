class AddedReentryToBatches < ActiveRecord::Migration[7.0]
  def change
    add_column :loan_insurance_batches, :re_entry, :integer
    add_column :loan_insurance_batches, :re_entry_batch_id, :integer
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
