class CreatePfrsFulfillmentCashFlows < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_fulfillment_cash_flows do |t|
      t.references :insurance_contract, null: false, foreign_key: true, foreign_key: { to_table: :pfrs_insurance_contracts }
      t.string :cash_flow_type
      t.decimal :amount, precision: 15, scale: 2
      t.date :expected_date
      t.decimal :present_value, precision: 10, scale: 2

      t.timestamps
    end
  end
end
