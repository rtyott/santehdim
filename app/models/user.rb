# Власний код: модель користувача (UC-01, UC-02, FR-001..FR-003, FR-014)
class User < ApplicationRecord
  ROLES = %w[customer manager admin].freeze
  ROLE_NAMES = { "customer" => "Покупець", "manager" => "Менеджер", "admin" => "Адміністратор" }.freeze

  has_secure_password # bcrypt-хеш пароля (NFR-002)
  has_many :orders, dependent: :nullify
  has_many :reviews, dependent: :destroy
  has_many :contact_messages, dependent: :nullify # звернення лишаються після видалення користувача

  before_validation { self.email = email.to_s.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email, presence: true, uniqueness: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, format: { with: /\A\+380\d{9}\z/, message: "має бути у форматі +380XXXXXXXXX" },
                    allow_blank: true
  validates :password, length: { minimum: 8 },
                       format: { with: /\A(?=.*[[:alpha:]])(?=.*\d).+\z/m, message: "має містити літери та цифри" },
                       allow_nil: true
  validates :role, inclusion: { in: ROLES }

  def staff?
    %w[manager admin].include?(role)
  end

  def admin?
    role == "admin"
  end

  def role_name
    ROLE_NAMES.fetch(role, role)
  end
end
