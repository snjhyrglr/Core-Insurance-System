class AddReleasedDetailsToProcessClaims < ActiveRecord::Migration[7.0]
  def change
    add_column :process_claims, :date_release, :date
    add_column :process_claims, :mode_payment, :string
    
  end
end
