class AddFiscalYearToTargets < ActiveRecord::Migration[7.0]
  def change
    add_reference :targets, :fiscal_year
  end
end
