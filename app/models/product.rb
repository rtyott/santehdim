# Власний код: модель товару
class Product < ApplicationRecord
  belongs_to :category
  has_many :reviews, dependent: :destroy
  has_many :order_items, dependent: :restrict_with_error
  has_many_attached :images # фото товару, Active Storage (FR-051)

  IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze

  validates :name, :sku, presence: true
  validates :sku, uniqueness: true
  validates :price, numericality: { greater_than: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :images_format

  scope :visible, -> { where(hidden: false) }

  # Текст для пошуку в нижньому регістрі: SQLite не вміє LOWER() для кирилиці
  before_save do
    self.search_text = [ name, sku, brand, description ].compact.join(" ").downcase
  end

  def in_stock?
    stock.to_i > 0
  end

  def main_image
    images.first
  end

  def average_rating
    approved = reviews.select(&:approved)
    return nil if approved.empty?
    (approved.sum(&:rating).to_f / approved.size).round(1)
  end

  private

  # Перевірка завантажених фото: формат і розмір (NFR-009)
  def images_format
    images.each do |image|
      errors.add(:images, "мають бути у форматі JPG, PNG або WebP") unless IMAGE_TYPES.include?(image.content_type)
      errors.add(:images, "мають бути не більше 5 МБ") if image.byte_size.to_i > 5.megabytes
    end
  end
end
