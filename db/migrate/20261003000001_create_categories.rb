# Власний код: міграція таблиці категорій (ієрархія через parent_id)
class CreateCategories < ActiveRecord::Migration[7.1]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      t.string :icon
      t.integer :position, default: 0, null: false
      t.references :parent, foreign_key: { to_table: :categories }
      t.timestamps
    end
  end
end
