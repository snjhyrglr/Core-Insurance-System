class CreateNonlifeInvoiceRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :nonlife_invoice_requests do |t|
      t.integer :policy_id
      t.string :policyholder_name
      t.text :policyholder_address
      t.decimal :net_amount, precision: 15, scale: 2
      t.decimal :amount, precision: 15, scale: 2
      t.decimal :vat, precision: 15, scale: 2
      t.string :agent
      t.string :plan
      t.string :branch_code
      t.string :requestor_name
      t.string :policy_number
      t.integer :status, default: 0

      t.timestamps
    end
  end
end
