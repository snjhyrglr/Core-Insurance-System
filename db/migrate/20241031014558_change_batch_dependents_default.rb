class ChangeBatchDependentsDefault < ActiveRecord::Migration[7.0]
  def change
    change_column_default :batch_dependents, :insurance_status, from: nil, to: 5
  end
end
