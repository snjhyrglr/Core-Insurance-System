class AddSFtoPfrsCoverage < ActiveRecord::Migration[7.0]
  def change
    add_column :pfrs_coverages, :service_fee, :decimal, precision: 10, scale: 2
    add_column :pfrs_coverages, :sf_monthly, :decimal, precision: 10, scale: 2
  end
end
