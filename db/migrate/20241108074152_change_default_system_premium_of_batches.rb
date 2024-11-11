class ChangeDefaultSystemPremiumOfBatches < ActiveRecord::Migration[7.0]
  def change
    change_column_default :batches, :system_premium, 0.0
  end
end
