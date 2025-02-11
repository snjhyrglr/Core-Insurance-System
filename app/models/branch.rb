class Branch < ApplicationRecord
  has_many :cashier_entries, class_name: 'Treasury::CashierEntry'
  has_many :vouchers, class_name: 'Accounting::Voucher'
  has_many :employees
  has_many :geo_regions
  belongs_to :territory
  def to_s 
    name
  end
end
