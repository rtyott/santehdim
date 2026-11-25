# Власний код: модульні тести моделі Review (відгуки користувачів)
require "test_helper"

class ReviewTest < ActiveSupport::TestCase
  test "покупець може залишити відгук на куплений товар" do
    review = Review.new(product: products(:mixer), user: users(:buyer), rating: 4, body: "Добре")
    assert review.valid?
  end

  test "не можна залишити відгук на товар, який не купували" do
    review = Review.new(product: products(:sink), user: users(:newcomer), rating: 5, body: "Чудово")
    assert_not review.valid?
    assert review.errors[:base].any?
  end

  test "оцінка лише від 1 до 5" do
    assert_not Review.new(product: products(:mixer), user: users(:buyer), rating: 6, body: "Текст").valid?
    assert_not Review.new(product: products(:mixer), user: users(:buyer), rating: 0, body: "Текст").valid?
  end

  test "текст відгуку обов'язковий і не довший за 2000 символів" do
    assert_not Review.new(product: products(:mixer), user: users(:buyer), rating: 5, body: "").valid?
    assert_not Review.new(product: products(:mixer), user: users(:buyer), rating: 5, body: "а" * 2001).valid?
  end

  test "скоупи модерації" do
    assert_includes Review.approved, reviews(:approved_review)
    assert_includes Review.pending, reviews(:pending_review)
    assert_not_includes Review.approved, reviews(:pending_review)
  end
end
