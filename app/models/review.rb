# Власний код: відгук — лише на куплений товар, один від покупця, з модерацією (FR-042, FR-043)
class Review < ApplicationRecord
  belongs_to :product
  belongs_to :user

  validates :rating, inclusion: { in: 1..5 }
  validates :body, presence: true, length: { maximum: 2000 }
  validate :user_bought_product, on: :create
  validate :one_review_per_product, on: :create

  scope :approved, -> { where(approved: true) }
  scope :pending, -> { where(approved: false) }

  # Чи купував користувач цей товар (відгук можна залишити лише на придбаний товар)
  def self.purchased?(user, product)
    OrderItem.joins(:order).where(orders: { user_id: user.id }, product_id: product.id).exists?
  end

  private

  def user_bought_product
    return if user.nil? || product.nil?

    errors.add(:base, "Відгук можна залишити лише на товар, який ви купували") unless Review.purchased?(user, product)
  end

  def one_review_per_product
    return if user.nil? || product.nil?

    errors.add(:base, "Ви вже залишили відгук на цей товар") if Review.exists?(user_id: user.id, product_id: product.id)
  end
end
