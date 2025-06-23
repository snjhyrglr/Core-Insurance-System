class ReferenceReceipt < ApplicationRecord
  belongs_to :created_by, class_name: "User"
  has_many :deposits, dependent: :destroy
  has_many :reference_receipt_group_remits, dependent: :destroy
  has_many :group_remits, through: :reference_receipt_group_remits

  validates :ref_no, presence: true, uniqueness: true

  def self.ransackable_attributes(auth_object = nil)
    super + ["ref_no"]
  end
end
