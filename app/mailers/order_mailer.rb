# Власний код: листи покупцю про замовлення — підтвердження і зміна статусу (FR-028, FR-029)
class OrderMailer < ApplicationMailer
  helper :application # money(), delivery_price_label() у шаблонах листів

  def confirmation(order)
    @order = order
    mail to: order.email, subject: "Замовлення №#{order.id} прийнято — СантехДім"
  end

  def status_changed(order)
    @order = order
    mail to: order.email, subject: "Замовлення №#{order.id}: #{order.status.downcase} — СантехДім"
  end
end
