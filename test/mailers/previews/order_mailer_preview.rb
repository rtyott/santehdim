# Власний код: попередній перегляд листів про замовлення — http://localhost:3000/rails/mailers
class OrderMailerPreview < ActionMailer::Preview
  def confirmation
    OrderMailer.confirmation(Order.order(:id).last)
  end

  def status_changed
    order = Order.where.not(ttn: nil).first || Order.first
    order.status = "Відправлено" # лише для показу, у базу не зберігається
    OrderMailer.status_changed(order)
  end
end
