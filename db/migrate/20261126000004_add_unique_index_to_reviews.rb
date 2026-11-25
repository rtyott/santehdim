# Власний код: один відгук на товар від одного покупця (FR-042)
class AddUniqueIndexToReviews < ActiveRecord::Migration[8.1]
  def up
    # Якщо дублікати вже є, залишаємо найперший відгук кожного покупця на товар
    execute <<~SQL
      DELETE FROM reviews
      WHERE id NOT IN (SELECT MIN(id) FROM reviews GROUP BY user_id, product_id)
    SQL
    add_index :reviews, [ :user_id, :product_id ], unique: true
  end

  def down
    remove_index :reviews, [ :user_id, :product_id ]
  end
end
