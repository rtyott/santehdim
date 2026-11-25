# Власний код: відгук (FR-042, FR-043)
class Review < ApplicationRecord
  belongs_to :product
  belongs_to :user

  validates :rating, inclusion: { in: 1..5 }
  validates :body, presence: true, length: { maximum: 2000 }
  validate :user_bought_product, on: :create

  scope :approved, -> { where(approved: true) }
  scope :pending, -> { where(approved: false) }

  private

  # Відгук можна залишити лише на придбаний товар
  def user_bought_product
    return if user.nil? || product.nil?
    bought = OrderItem.joins(:order)
                      .where(orders: { user_id: user.id }, product_id: product.id)
                      .exists?
    errors.add(:base, "Відгук можна залишити лише на товар, який ви купували") unless bought
  end
end
