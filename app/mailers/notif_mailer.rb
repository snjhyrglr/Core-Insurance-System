class NotifMailer < ApplicationMailer

  # Subject can be set in your I18n file at config/locales/en.yml
  # with the following lookup:
  #
  #   en.notif_mailer.new_notif_email.subject
  #
  def new_notif_email
    @greeting = "Hi"

    mail to: "to@example.org"
  end
end
