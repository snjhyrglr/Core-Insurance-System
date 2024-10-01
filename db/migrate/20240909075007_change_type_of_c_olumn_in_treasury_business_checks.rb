class ChangeTypeOfCOlumnInTreasuryBusinessChecks < ActiveRecord::Migration[7.0]
  def change
    change_column :treasury_business_checks, :check_number, :string
  end
end
