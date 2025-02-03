class AddAgreementToDeniedMembers < ActiveRecord::Migration[7.0]
  def change
    add_reference :denied_members, :agreement, foreign_key: true
    change_column_null :denied_members, :group_remit_id, true
  end
end
