class CreateProposalBenefits < ActiveRecord::Migration[7.0]
  def change
    create_table :proposal_benefits do |t|
      t.references :proposal, polymorphic: true#, null: false
      t.references :benefit#, null: false, foreign_key: true
      t.decimal :cov_amount, precision: 15, scale: 3
      t.decimal :prem, precision: 15, scale: 3

      t.timestamps
    end
  end
end
