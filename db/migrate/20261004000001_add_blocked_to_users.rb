# Власний код: можливість блокувати обліковий запис (керування користувачами, FR-053)
class AddBlockedToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :blocked, :boolean, null: false, default: false
  end
end
