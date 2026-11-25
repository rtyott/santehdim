# Власний код: замовлення посилається на спосіб доставки і зберігає її вартість та адресу на момент покупки
class AddDeliveryDetailsToOrders < ActiveRecord::Migration[8.1]
  class DeliveryMethodRow < ActiveRecord::Base
    self.table_name = "delivery_methods"
  end

  class OrderRow < ActiveRecord::Base
    self.table_name = "orders"
  end

  def up
    rename_column :orders, :delivery_method, :delivery_name # назва способу на момент замовлення
    add_reference :orders, :delivery_method, foreign_key: true
    add_column :orders, :delivery_cost, :decimal, precision: 10, scale: 2, null: false, default: 0
    add_column :orders, :city, :string
    add_column :orders, :city_ref, :string      # ідентифікатор міста в API «Нової пошти»
    add_column :orders, :warehouse, :string
    add_column :orders, :warehouse_ref, :string # ідентифікатор відділення в API «Нової пошти»
    add_column :orders, :ttn, :string           # номер експрес-накладної

    # Наявні замовлення прив'язуються до способу за назвою і отримують тодішню вартість доставки
    OrderRow.reset_column_information
    DeliveryMethodRow.find_each do |method|
      OrderRow.where(delivery_name: method.name).update_all(delivery_method_id: method.id, delivery_cost: method.price)
    end
  end

  def down
    remove_column :orders, :ttn
    remove_column :orders, :warehouse_ref
    remove_column :orders, :warehouse
    remove_column :orders, :city_ref
    remove_column :orders, :city
    remove_column :orders, :delivery_cost
    remove_reference :orders, :delivery_method, foreign_key: true
    rename_column :orders, :delivery_name, :delivery_method
  end
end
