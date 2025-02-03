class AddInsuranceTypesToFinanceTables < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :product_category, :integer, default: 2
    add_column :accounting_vouchers, :product_category, :integer, default: 2
  end
end
