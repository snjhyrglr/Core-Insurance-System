class Branch < ApplicationRecord
  has_many :cashier_entries, class_name: 'Treasury::CashierEntry'
  has_many :vouchers, class_name: 'Accounting::Voucher'
  has_many :employees
  # has_many :geo_regions
  belongs_to :territory, optional: true
  has_many :geo_regions

  belongs_to :geo_region, optional: true
  belongs_to :geo_province, optional: true
  belongs_to :geo_municipality, optional: true
  belongs_to :geo_barangay, optional: true

  def to_s
    name
  end

  def get_address
    # unless geo_province_id.nil? && geo_municipality_id.nil? && geo_barangay_id.nil?
    #   "#{street}, #{geo_municipality.name}, #{geo_province.name}, #{geo_region.name}"
    # end
    # street = self.street if !self.street.blank?
    # [street, geo_barangay&.name, geo_municipality&.name, geo_province&.name, geo_region&.name].compact.join(', ')
    street
  end

  def get_analysts
    employees.includes(:user).where(user: { rank: :analyst})
  end

  def self.select_transfer(branch_id)
    where.not(id: branch_id)
  end
end
