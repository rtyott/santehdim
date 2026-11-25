# Власний код: міграція таблиці товарів
class CreateProducts < ActiveRecord::Migration[7.1]
  def change
    create_table :products do |t|
      t.references :category, null: false, foreign_key: true
      t.string :name, null: false
      t.string :sku, null: false
      t.string :brand
      t.string :material
      t.string :color
      t.text :description
      t.decimal :price, precision: 10, scale: 2, null: false, default: 0
      t.integer :stock, null: false, default: 0
      t.boolean :featured, null: false, default: false
      t.boolean :hidden, null: false, default: false
      t.text :search_text
      t.timestamps
    end
    add_index :products, :sku, unique: true
  end
end
