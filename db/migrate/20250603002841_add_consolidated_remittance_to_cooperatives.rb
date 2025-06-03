class AddConsolidatedRemittanceToCooperatives < ActiveRecord::Migration[7.0]
  def change
    add_column :cooperatives, :consolidated_remittance, :boolean, default: false
  end
end

