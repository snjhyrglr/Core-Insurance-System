module NotificationHelper
  extend ActiveSupport::Concern

  def notify_head(subject, message)
    User.where(rank: :head).find_each do |head_user|
      NotifMailer.head_notification(head_user, subject, message).deliver_now
    end
  end
end 