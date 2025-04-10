class ReferenceReceipt < ApplicationRecord
  belongs_to :group_remit
  belongs_to :created_by, class_name: "User"
  has_many :deposits, dependent: :destroy

  validates :ref_no, presence: true, uniqueness: true

  def self.ransackable_attributes(auth_object = nil)
    super + ["ref_no"]
  end
end
