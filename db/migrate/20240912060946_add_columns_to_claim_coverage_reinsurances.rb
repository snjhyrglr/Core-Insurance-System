class AddColumnsToClaimCoverageReinsurances < ActiveRecord::Migration[7.0]
  def change
    add_reference :claim_reinsurances, :user
    add_column :claim_coverage_reinsurances, :status, :integer
    add_column :claim_coverage_reinsurances, :reported, :string
    add_column :claim_coverage_reinsurances, :recovered, :string
    add_column :claim_reinsurances, :date_request, :date
    add_column :claim_reinsurances, :recover, :integer
    # add_column :claim_reinsurances, :confirmation, :integer
  end
end
 