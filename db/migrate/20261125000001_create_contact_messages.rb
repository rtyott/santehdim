# Власний код: звернення через форму зворотного зв'язку
class CreateContactMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :contact_messages do |t|
      t.references :user, foreign_key: true # заповнюється, якщо звернення надіслав покупець, що увійшов
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone
      t.string :subject, null: false
      t.text :body, null: false
      t.string :status, null: false, default: "Нове"
      t.text :admin_reply
      t.datetime :replied_at
      t.timestamps
    end
    add_index :contact_messages, :status
  end
end
