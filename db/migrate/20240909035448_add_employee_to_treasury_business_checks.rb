class AddEmployeeToTreasuryBusinessChecks < ActiveRecord::Migration[7.0]
  def change
    # add_reference :treasury_business_checks, :employee, null: false, foreign_key: true
  end
end
