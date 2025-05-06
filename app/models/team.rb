class Team < ApplicationRecord
  has_many :employee_teams
  has_many :employees, through: :employee_teams
  has_many :emp_agreements
  has_many :agreements, through: :emp_agreements
  has_many :agreements
  has_many :team_districts, dependent: :destroy
  has_many :cooperatives, through: :team_districts
  has_many :notifications, as: :notifiable, dependent: :destroy
  has_many :process_coverages
  belongs_to :branch

  scope :with_underwriting, -> { where('name LIKE ?', '%Underwriting%') }

  def to_s
    name
  end

  def get_team_head(val=nil)
    if val == "name"
      employee_teams.find_by(head: true).employee
    elsif val == "pos"
      employee_teams.find_by(head: true).employee.designation
    elsif val == "email"
      employee_teams.find_by(head: true).employee.user.email
    end
  end

  def get_team_members
    employee_teams.where.not(head: true)
  end

  def for_assignment_count
    process_coverages.where(status: :for_process).where(processor: nil).count
  end

  def for_process_count
    process_coverages.where(status: :for_process).where.not(processor: nil).count
  end

  def approved_count
    process_coverages.where(status: :approved).count
  end

  def get_approver
    employee_teams.find_by(head: true)&.employee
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
