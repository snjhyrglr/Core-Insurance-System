class CreateLifeInvoiceRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :life_invoice_requests do |t|
      t.references :invoicable, polymorphic: true, null: false
      t.integer :status, default: 0

      t.timestamps
    end
  end
end
