class Report < ApplicationRecord
  belongs_to :user

  enum status: {completed: 0, in_progress: 1, failed: 2}
  enum report_type: {
    ua_processed: 0
  }
end
