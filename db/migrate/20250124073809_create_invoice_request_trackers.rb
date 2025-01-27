class CreateInvoiceRequestTrackers < ActiveRecord::Migration[7.0]
  def change
    create_table :invoice_request_trackers do |t|
      t.references :trackable, polymorphic: true, null: false
      t.references :invoice, null: false, foreign_key: {to_table: :treasury_cashier_entries}

      t.timestamps
    end
  end
end
