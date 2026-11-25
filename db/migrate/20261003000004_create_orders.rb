# Власний код: міграція таблиці замовлень
class CreateOrders < ActiveRecord::Migration[7.1]
  def change
    create_table :orders do |t|
      t.references :user, foreign_key: true
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone, null: false
      t.string :delivery_method, null: false
      t.string :payment_method, null: false
      t.string :address
      t.text :comment
      t.string :status, null: false, default: "Нове"
      t.decimal :discount, precision: 10, scale: 2, null: false, default: 0
      t.decimal :total, precision: 10, scale: 2, null: false, default: 0
      t.timestamps
    end
  end
end
