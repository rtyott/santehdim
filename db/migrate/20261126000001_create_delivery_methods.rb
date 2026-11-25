# Власний код: способи доставки зберігаються в базі й редагуються в адмінці (замість константи Order::DELIVERY)
class CreateDeliveryMethods < ActiveRecord::Migration[8.1]
  # Окремий клас лише для міграції, щоб не залежати від майбутніх змін моделі DeliveryMethod
  class DeliveryMethodRow < ActiveRecord::Base
    self.table_name = "delivery_methods"
  end

  def up
    create_table :delivery_methods do |t|
      t.string :name, null: false
      t.string :kind, null: false # pickup / nova_poshta / courier — від типу залежать поля адреси
      t.decimal :price, precision: 10, scale: 2, null: false, default: 0
      t.decimal :free_from, precision: 10, scale: 2 # безкоштовно від цієї суми товарів
      t.text :description
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :delivery_methods, :name, unique: true

    # Ті самі способи, що були в константі, щоб наявні замовлення не втратили доставку
    DeliveryMethodRow.reset_column_information
    now = Time.current
    DeliveryMethodRow.insert_all([
      { name: "Самовивіз", kind: "pickup", price: 0, position: 1,
        description: "Безкоштовно з магазину в Івано-Франківську, вул. Карпатська, 15." },
      { name: "Нова пошта", kind: "nova_poshta", price: 80, free_from: 3000, position: 2,
        description: "У відділення або поштомат по всій Україні за 1–3 дні." },
      { name: "Кур'єр", kind: "courier", price: 150, position: 3,
        description: "Кур'єром за адресою по Івано-Франківську в день замовлення." }
    ].map { |row| { free_from: nil }.merge(row).merge(active: true, created_at: now, updated_at: now) })
  end

  def down
    drop_table :delivery_methods
  end
end
