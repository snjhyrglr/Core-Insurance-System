class AddFixedPremiumToAgreementBenefits < ActiveRecord::Migration[7.0]
  def change
    add_column :agreement_benefits, :fixed_premium, :boolean
    add_column :agreements, :remit_type, :string
  end
end
