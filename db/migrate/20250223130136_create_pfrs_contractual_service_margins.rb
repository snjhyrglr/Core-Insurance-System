class CreatePfrsContractualServiceMargins < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_contractual_service_margins do |t|
      t.references :pfrs_insurance_contract, null: false, foreign_key: true, index: { name: 'index_pfrs_csm_on_pfrs_ic' }
      t.decimal :initial_csm, precision: 10, scale: 2
      t.decimal :remaining_csm, precision: 10, scale: 2

      t.timestamps
    end
  end
end
