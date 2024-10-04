class AddHibToBenefit < ActiveRecord::Migration[7.0]
  def change
    add_column :benefits, :hib, :boolean
  end
end
