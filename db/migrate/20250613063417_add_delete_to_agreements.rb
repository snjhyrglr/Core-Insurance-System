class AddDeleteToAgreements < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :deleted, :boolean, default: false
  end
end
