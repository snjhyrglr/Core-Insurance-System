class AddReferenceFieldsToGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_column :group_remits, :ref_no, :string
    add_column :group_remits, :ref_date, :date
  end
end
