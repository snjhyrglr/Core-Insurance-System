class Notification < ApplicationRecord
  belongs_to :notifiable, polymorphic: true
  belongs_to :process_coverage, optional: true, dependent: :destroy

  scope :unread, -> { where(viewed: false) }


  def self.get_user_notifications(current_date, teams)
    where(notifiable: teams, created_at: current_date.beginning_of_week..current_date.end_of_week)
  end
end
