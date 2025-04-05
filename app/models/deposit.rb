class Deposit < ApplicationRecord
  belongs_to :reference_receipt
  belongs_to :uploader, class_name: 'User', foreign_key: 'uploader_id', optional: true

  mount_uploader :deposit_attachment, DepositAttachmentUploader
  
end
