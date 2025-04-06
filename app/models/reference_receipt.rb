class ReferenceReceipt < ApplicationRecord
  belongs_to :group_remit
  belongs_to :created_by, class_name: "User"

  has_many :deposits, dependent: :destroy  # Ensure the relationship is set up properly

end
