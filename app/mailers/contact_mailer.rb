# Власний код: листи зворотного зв'язку — сповіщення персоналу і відповідь клієнту
class ContactMailer < ApplicationMailer
  # Нове звернення: лист усім активним менеджерам і адміністраторам
  def new_message(message)
    @message = message
    recipients = User.where(role: %w[manager admin], blocked: false).pluck(:email)
    return if recipients.empty?

    mail to: recipients, reply_to: message.email,
         subject: "Нове звернення №#{message.id}: #{message.subject}"
  end

  # Відповідь магазину на звернення
  def reply(message)
    @message = message
    mail to: message.email, subject: "Відповідь на ваше звернення №#{message.id} — СантехДім"
  end
end
