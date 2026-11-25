# Файл згенеровано `rails new`; методи-помічники написано власноруч
module ApplicationHelper
  # Лінійні SVG-іконки замість емодзі
  ICONS = {
    cart:  '<circle cx="9" cy="21" r="1"/><circle cx="20" cy="21" r="1"/><path d="M1 1h4l2.7 13.4a2 2 0 0 0 2 1.6h9.7a2 2 0 0 0 2-1.6L23 6H6"/>',
    heart: '<path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1-1.1a5.5 5.5 0 0 0-7.8 7.8l1 1.1L12 21l7.8-7.6 1-1.1a5.5 5.5 0 0 0 0-7.7z"/>',
    user:  '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
    panel: '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 9h18M9 21V9"/>',
    menu:  '<path d="M3 6h18M3 12h18M3 18h18"/>',
    close: '<path d="M18 6 6 18M6 6l12 12"/>',
    image: '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="m21 15-5-5L5 21"/>',
    drop:  '<path d="M12 2.7l5.7 5.6a8 8 0 1 1-11.3 0z"/>'
  }.freeze

  def icon(name, filled: false, size: 18)
    fill = filled ? "currentColor" : "none"
    %(<svg class="icon" width="#{size}" height="#{size}" viewBox="0 0 24 24" fill="#{fill}" stroke="currentColor" ) +
      %(stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">#{ICONS.fetch(name)}</svg>)
  end

  def svg_icon(name, **options)
    icon(name, **options).html_safe # SVG береться лише з константи ICONS, тому безпечний
  end

  # Фото товару або заглушка, якщо фото ще не завантажено
  def product_photo(product, css: "product-photo")
    if product.images.attached?
      image_tag product.main_image, alt: product.name, class: css, loading: "lazy"
    else
      tag.div(class: "no-photo") { svg_icon(:image, size: 40) + tag.span("Фото незабаром") }
    end
  end

  def money(value)
    number_to_currency(value, unit: "грн", format: "%n %u", delimiter: " ", separator: ",", precision: 2)
  end

  def stars(rating)
    full = rating.to_f.round
    ("★" * full) + ("☆" * (5 - full))
  end

  def status_class(status)
    {
      "Нове" => "st-new", "Оплачено" => "st-paid", "В обробці" => "st-work",
      "Відправлено" => "st-sent", "Виконано" => "st-done", "Скасовано" => "st-cancel",
      "Закрито" => "st-done" # статус звернення; «Нове» і «В роботі» спільні із замовленнями
    }.fetch(status, "")
  end

  # Посилання на відстеження посилки «Нової пошти». Адреса починається з фіксованого
  # https://novaposhta.ua/, а номер накладної екранується — підставити javascript: неможливо
  def tracking_link(order, text = order.ttn, **options)
    url = "https://novaposhta.ua/tracking/?cargo_number=#{ERB::Util.url_encode(order.ttn)}"
    link_to text, url, target: "_blank", rel: "noopener", **options
  end

  # Ціна доставки для показу: «80,00 грн, безкоштовно від 3 000,00 грн» або «безкоштовно» (FR-071)
  def delivery_price_label(method, goods_total = nil)
    cost = goods_total ? method.cost_for(goods_total) : method.price
    return "безкоштовно" if cost.zero?

    label = money(cost)
    label += ", безкоштовно від #{money(method.free_from)}" if method.free_from.present?
    label
  end

  # Список категорій з відступами для випадаючого списку в адмінці
  def category_options(categories = Category.roots.includes(children: :children), depth = 0)
    categories.flat_map do |c|
      [ [ "#{'— ' * depth}#{c.name}", c.id ] ] + category_options(c.children, depth + 1)
    end
  end
end
