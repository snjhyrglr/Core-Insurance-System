class AddApprovedPremiumToGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_column :group_remits, :approved_premium, :decimal, precision: 15, scale: 2
  end
end
