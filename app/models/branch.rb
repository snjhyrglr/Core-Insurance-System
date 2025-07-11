class Branch < ApplicationRecord
  has_many :cashier_entries, class_name: 'Treasury::CashierEntry'
  has_many :vouchers, class_name: 'Accounting::Voucher'
  has_many :employees
  # has_many :geo_regions
  belongs_to :territory, optional: true
  has_many :geo_regions
  has_many :cooperatives, through: :geo_regions
  has_many :process_claims, through: :cooperatives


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
    employees.includes(:user).where(user: { rank: :analyst, approved: true })
  end

  def get_head_underwriter
    employees.includes(:user).where(user: { rank: [:head, :branch_head] }, department_id: [17, 16]).last
  end

  def self.select_transfer(branch_id)
    where.not(id: branch_id)
  end

  def p_sheet_approver(type)
    case type
    when "name"
      case id
        when 1 then "Glady Jean De Vera"
        when 2 then "Joanna Mae Cruz"
        when 3 then "Sylvia Quinesio"
        when 4 then "Gay Marie Sayloon"
        when 5 then "Kyle Rod De Leon"
        end
      when "designation"
        case id
        when 1 then "Underwriting Head"
        when 2 then "Underwriting Supervisor"
        when 3 then "COSO for Visayas"
        when 4 then "Underwriting & Claims Supervisor (Life)"
        when 5 then "Underwriting & Claims Supervisor (Life)"
      end
    end
  end

  def p_sheet_coso(branch_id, type)
    case type
    when "name"
      case branch_id
      when 1,6 then "Cecilia M. Laguna"
      when 2 then "Sylvia Quinesio"
      when 3,4,5 then "Jackelyn P. Ballena"
      end
    when "designation"
      case branch_id
      when 1,6 then "COSO for Mindanao"
      when 2 then "COSO for Visayas"
      when 3,4,5 then "COSO For Luzon"
      end
    end
  end
end
