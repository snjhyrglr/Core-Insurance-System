class CreateAgreementRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :agreement_requests do |t|
      t.references :cooperative#, null: false, foreign_key: true
      t.references :plan#, null:t false, foreign_key: true
      t.references :user 
      t.integer :status 
      
      t.timestamps
    end
  end
end
