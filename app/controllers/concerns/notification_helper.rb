module NotificationHelper
  include Sidekiq::Job
  extend ActiveSupport::Concern

  def notify_head(subject, message, current_user)
    head_user = current_user.userable.teams.first.employee_teams.find_by(head: true)&.employee
    # User.where(rank: :head).find_each do |head_user|
    NotifMailer.head_notification(head_user, subject, message).deliver_now
    # end
  end

  def notify_coop(subject, message, coop)
    NotifMailer.coop_notification(coop, subject, message).deliver_now
  end
end 