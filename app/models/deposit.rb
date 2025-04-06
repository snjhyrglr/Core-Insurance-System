class Deposit < ApplicationRecord
  belongs_to :reference_receipt
  belongs_to :uploader, class_name: 'User', foreign_key: 'uploader_id', optional: true

  mount_uploader :deposit_attachment, DepositAttachmentUploader
  
  # Validate presence of deposit_attachment
  validates :deposit_attachment, presence: { message: 'Please upload a deposit slip.' }

  # Call custom validation method to check file type and size
  validate :validate_file

  private

  # Custom validation method to check file type and size
  def validate_file
    if deposit_attachment.present?
      # Check if the file extension is allowed
      unless DepositAttachmentUploader.new.extension_whitelist.include?(deposit_attachment.file.extension)
        errors.add(:deposit_attachment, "has an invalid file type. Allowed types are: JPG, JPEG, GIF, PNG, PDF.")
      end
  
      # Check if the file size is within the allowed range
      if deposit_attachment.size > 5.megabytes
        errors.add(:deposit_attachment, "should not exceed 5 MB.")
      end
    end
  end
  
end
