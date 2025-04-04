class AddReferenceAmountToGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_column :group_remits, :ref_amount, :decimal
  end
end
