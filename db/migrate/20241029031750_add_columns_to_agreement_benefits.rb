class AddColumnsToAgreementBenefits < ActiveRecord::Migration[7.0]
  def change
    add_reference :agreement_benefits, :relationship
    add_column :product_benefits, :max_confinement, :integer, :default => 10
    add_column :product_benefits, :begin_confinement, :integer, :default => 0
  end
end
