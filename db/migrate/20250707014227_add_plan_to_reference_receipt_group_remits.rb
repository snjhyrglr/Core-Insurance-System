class AddPlanToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_column :reference_receipt_group_remits, :plan, :string
  end
end
