class ReferenceReceipt < ApplicationRecord
  include MeiliSearch::Rails

  meilisearch do
    attribute :ref_no, :ref_date, :created_by_id, :ar_type

    filterable_attributes [:ref_no, :created_by_id, :ar_type]
  end

  belongs_to :created_by, class_name: "User"
  has_many :deposits, dependent: :destroy
  has_many :reference_receipt_group_remits, dependent: :destroy
  has_many :group_remits, through: :reference_receipt_group_remits

  validates_presence_of :ar_type
  validates :ref_no, presence: true, uniqueness: true
  validates :ar_type, presence: true, inclusion: {
    in: ["Payment", "Payment with document", "Document"],
    message: "%{value} is not a valid AR type"
  }

  def self.ransackable_attributes(auth_object = nil)
    super + ["ref_no"]
  end
end
