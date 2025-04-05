class ReferenceReceipt < ApplicationRecord
  belongs_to :group_remit
  belongs_to :created_by, class_name: "User"

end
