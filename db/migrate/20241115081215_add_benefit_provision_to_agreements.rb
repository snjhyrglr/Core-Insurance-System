class AddBenefitProvisionToAgreements < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :benefit_provision, :string
  end
end
