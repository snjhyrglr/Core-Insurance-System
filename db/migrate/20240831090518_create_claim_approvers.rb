class CreateClaimApprovers < ActiveRecord::Migration[7.0]
  def change
    create_table :claim_approvers do |t|
      t.references :process_claim#, null: false, foreign_key: true
      t.references :authority_level#, null: false, foreign_key: true
      t.references :user#, null: false, foreign_key: true

      t.timestamps
    end
  end
end
