# Власний код: попередній перегляд листів у браузері — http://localhost:3000/rails/mailers
class ContactMailerPreview < ActionMailer::Preview
  def new_message
    ContactMailer.new_message(ContactMessage.unanswered.first || sample_message)
  end

  def reply
    ContactMailer.reply(ContactMessage.where.not(replied_at: nil).first || sample_message(answered: true))
  end

  private

  # Запасний варіант, якщо в базі ще немає звернень
  def sample_message(answered: false)
    ContactMessage.new(id: 0, name: "Петро Іваненко", email: "petro@example.com", subject: "Питання про товар",
                       body: "Чи підійде ця душова система для тиску 2 бар?", created_at: Time.current,
                       admin_reply: ("Так, система працює від 1 бар." if answered), replied_at: (Time.current if answered))
  end
end
