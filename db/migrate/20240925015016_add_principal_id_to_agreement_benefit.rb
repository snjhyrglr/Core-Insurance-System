class AddPrincipalIdToAgreementBenefit < ActiveRecord::Migration[7.0]
  def change
    add_column :agreement_benefits, :principal_id, :integer
    add_column :claim_coverages, :ifrs_code, :string
  end
end
