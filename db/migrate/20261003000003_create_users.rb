# Власний код: міграція таблиці користувачів (структура з SRS, п. 5.1)
class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone
      t.string :password_digest, null: false
      t.string :role, null: false, default: "customer"
      t.timestamps
    end
    add_index :users, :email, unique: true
  end
end
