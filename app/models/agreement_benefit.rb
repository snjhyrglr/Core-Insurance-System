class AgreementBenefit < ApplicationRecord
  # before_save :upcase_name

  validates_presence_of :name, :min_age, :max_age, :exit_age #, :insured_type, :with_dependent


  has_many :dependents, class_name: 'AgreementBenefit', foreign_key: 'principal_id'
  belongs_to :principal, class_name: 'AgreementBenefit', optional: true

  has_many :batches
  has_many :batch_dependents
  has_many :product_benefits, dependent: :destroy
  # has_many :dependent_benefits, dependent: :destroy
  has_many :benefits, through: :product_benefits
  has_many :prcoess_claims
  belongs_to :agreement, optional: true
  belongs_to :plan, optional: true
  belongs_to :proposal, optional: true
  belongs_to :relationship, optional: true

  accepts_nested_attributes_for :product_benefits, reject_if: :all_blank, allow_destroy: true

  scope :with_name_like, -> (name) { where('name LIKE ?', "%#{name}%") }
  scope :for_principals, -> {
    joins(:product_benefits)
    .where(principal_id: nil, relationship_id: nil, product_benefits: {main: true})
    .distinct
  }

  def to_s
    name
  end

  enum insured_type: {
    principal: 1,
    dependent_spouse: 2,
    dependent_parent: 3,
    dependent_children: 4,
    dependent_sibling: 5,
    ranking_option_4: 6,
    ranking_option_3: 7,
    ranking_option_2: 8,
    ranking_option_1: 9
  }

  # def upcase_name
  #   self.name = self.name.upcase
  # end

  def get_product_benefits
    self.product_benefits
  end

  def get_hib_confinement_days
    product_benefits.find_by(hib: true)
  end

  def verify_hib_content
    self.product_benfits.join(benefit)
  end
end
