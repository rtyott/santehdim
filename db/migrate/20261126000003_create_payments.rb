# Власний код: платежі за замовлення — кожна спроба оплати окремим записом (FR-080..FR-084)
class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.string :provider, null: false                     # test — навчальний платіжний шлюз
      t.string :reference, null: false                    # унікальний номер спроби оплати
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string :status, null: false, default: "pending"   # pending / success / failure
      t.string :external_id                               # номер транзакції, виданий шлюзом
      t.json :payload                                     # остання відповідь платіжної системи
      t.datetime :paid_at
      t.timestamps
    end
    add_index :payments, :reference, unique: true

    add_column :orders, :paid_at, :datetime
  end
end
