class Branch < ApplicationRecord
  has_many :cashier_entries, class_name: 'Treasury::CashierEntry'
  has_many :vouchers, class_name: 'Accounting::Voucher'
  has_many :employees
  # has_many :geo_regions
  belongs_to :territory
  belongs_to :geo_region
  belongs_to :geo_province
  belongs_to :geo_municipality
  belongs_to :geo_barangay
  def to_s 
    name
  end
end
