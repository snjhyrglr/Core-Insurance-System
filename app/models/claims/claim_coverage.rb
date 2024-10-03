class Claims::ClaimCoverage < ApplicationRecord
  belongs_to :process_claim
  belongs_to :batch, optional: true
  validates :coverage_type, :effectivity, :expiry, presence: true
  before_save :before_save_coverage
  has_many :claim_coverage_reinsurances, dependent: :destroy
  # belongs_to :coverageable, polymorphic: true

  Coverage_status = ['Current', 'Previous']
  Status = ['Approved', 'Denied', 'Pending', 'Reconsider']

  def before_save_coverage
    unless self.coverage_type=='Current'
      self.amount_cover = 0
      self.status = ''
    end
  end

  def self.to_csv
    CSV.generate do |csv|
      csv << ['id', 'Date File','Cooperative', 'Marketing', 'Region', 'Insured', 'Age', 'Plan', 'ORNO', 'OR date', 'Amount', 'Amount Released', 'Claim Type', 'Medical Code', 'Nature of Claim', 'Claim Status', 'Route',
'Retrieval', 'Processor', 'CA Team', 'created_at', 'Code']
      all.each do |reg|
        pc = reg.process_claim
        csv << [reg.id, pc.date_file, pc.cooperative.name, pc.agreement.agent, pc.cooperative.geo_region, pc.insurable.get_fullname, pc.age, pc.agreement.plan, reg.orno, reg.or_date,reg.amount,
reg.amount_cover, pc.claim_type, pc.cause, pc.claim_type_nature, pc.status.humanize, pc.claim_route.humanize, pc.claim_retrieval, pc.user, 'CA Team', pc.created_at, reg.ifrs_code]
      end
    end
  end

  def get_duration
    date_start = effectivity
    date_end = process_claim.date_incident
    years = date_end.year - date_start.year
    months = date_end.month - date_start.month
    days = date_end.day - date_start.day

    if days < 0
      months -= 1
      days = (date_end.prev_month.end_of_month.day - date_start.day) + date_end.day
      # days += (date_start.next_month - date_start).day
    end
    if months < 0
      years -= 1
      months += 12
    end
    return "#{years} years, #{months} months, #{days} days"
  end
  # belongs_to :coverageable, polymorphic: true
end
