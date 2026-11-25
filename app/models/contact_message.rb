# Власний код: звернення через форму зворотного зв'язку (FR-060..FR-064)
class ContactMessage < ApplicationRecord
  STATUSES = [ "Нове", "В роботі", "Закрито" ].freeze
  SUBJECTS = [ "Питання про товар", "Замовлення та доставка", "Оплата",
               "Повернення та гарантія", "Співпраця", "Інше" ].freeze

  belongs_to :user, optional: true # гість теж може написати

  before_validation do
    self.email = email.to_s.strip.downcase
    self.name = name.to_s.strip
  end

  validates :name, presence: true, length: { maximum: 100 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, format: { with: /\A\+380\d{9}\z/, message: "має бути у форматі +380XXXXXXXXX" },
                    allow_blank: true
  validates :subject, inclusion: { in: SUBJECTS }
  validates :body, presence: true, length: { minimum: 10, maximum: 3000 }
  validates :status, inclusion: { in: STATUSES }
  validates :admin_reply, length: { maximum: 3000 }

  scope :recent, -> { order(created_at: :desc) }
  scope :unanswered, -> { where(status: "Нове") }

  def answered?
    replied_at.present?
  end

  # Відповідь менеджера: зберігається, звернення закривається, клієнт отримує лист
  def reply!(text)
    self.admin_reply = text.to_s.strip
    if admin_reply.blank?
      errors.add(:admin_reply, :blank)
      return false
    end
    self.replied_at = Time.current
    self.status = "Закрито"
    save && ContactMailer.reply(self).deliver_later
  end
end
