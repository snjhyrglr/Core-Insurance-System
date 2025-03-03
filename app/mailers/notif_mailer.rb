class NotifMailer < ApplicationMailer
  default from: 'it@1cisp.example'

  # Subject can be set in your I18n file at config/locales/en.yml
  # with the following lookup:
  #
  #   en.notif_mailer.new_notif_email.subject
  #
  def new_notif_email
    @greeting = "Hi"

    mail to: "to@example.org"
  end

  def head_notification(user, subject, message)
    @user = user
    @message = message
    
    mail(
      to: 'it@1cisp.coop',
      subject: subject
    )
  end

  def coop_notification(coop, subject, message)
    @coop = coop
    @message = message

    mail(
      to: 'it@1cisp.coop',
      subject: subject
    )
  end
end
