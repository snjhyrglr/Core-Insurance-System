module EmailNotifier
  extend ActiveSupport::Concern

  class_methods do
    def notify_heads(subject, message)
      User.where(head: true).find_each do |head_user|
        NotifMailer.head_notification(head_user, subject, message).deliver_later
      end
    end
  end

  def notify_head(subject, message)
    self.class.notify_heads(subject, message)
  end
end 