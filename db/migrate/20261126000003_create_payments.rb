# Власний код: платежі за замовлення — кожна спроба оплати окремим записом (FR-080..FR-084)
class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.string :provider, null: false                     # liqpay або test (тестовий шлюз)
      t.string :reference, null: false                    # унікальний номер спроби, у LiqPay це order_id
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string :status, null: false, default: "pending"   # pending / success / failure / reversed
      t.string :external_id                               # payment_id транзакції в LiqPay
      t.json :payload                                     # остання відповідь платіжної системи
      t.datetime :paid_at
      t.timestamps
    end
    add_index :payments, :reference, unique: true

    add_column :orders, :paid_at, :datetime
  end
end
