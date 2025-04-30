class AddBranchToProcessCoverage < ActiveRecord::Migration[7.0]
  def change
    add_reference :process_coverages, :branch#, null: false, foreign_key: true
  end
end
