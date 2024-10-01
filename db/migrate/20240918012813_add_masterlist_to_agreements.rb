class AddMasterlistToAgreements < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :masterlists, :json
  end
end
