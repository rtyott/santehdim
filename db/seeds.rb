# Власний код: тестові дані — доставка, категорії, товари, користувачі, замовлення, відгуки, звернення
# Запуск: bin/rails db:seed (повторний запуск очищає й заповнює базу заново)

Product.find_each { |product| product.images.purge }
ContactMessage.delete_all
Review.delete_all
Payment.delete_all
OrderItem.delete_all
Order.delete_all
DeliveryMethod.delete_all
Product.delete_all
Category.where.not(parent_id: nil).delete_all
Category.delete_all
User.delete_all

pickup = DeliveryMethod.create!(name: "Самовивіз", kind: "pickup", price: 0, position: 1,
                                description: "Безкоштовно з магазину в Івано-Франківську, вул. Карпатська, 15.")
nova_poshta = DeliveryMethod.create!(name: "Нова пошта", kind: "nova_poshta", price: 80, free_from: 3000, position: 2,
                                     description: "У відділення або поштомат по всій Україні за 1–3 дні.")
DeliveryMethod.create!(name: "Кур'єр", kind: "courier", price: 150, position: 3,
                       description: "Кур'єром за адресою по Івано-Франківську в день замовлення.")

def category(name, parent: nil, position: 0)
  Category.create!(name: name, parent: parent, position: position)
end

mixers   = category("Змішувачі", position: 1)
kitchen  = category("Для кухні", parent: mixers, position: 1)
bath_mix = category("Для ванної", parent: mixers, position: 2)
sinks    = category("Раковини", position: 2)
toilets  = category("Унітази", position: 3)
bath     = category("Ванни і душ", position: 4)
tubs     = category("Ванни", parent: bath, position: 1)
showers  = category("Душові системи", parent: bath, position: 2)
pipes    = category("Труби і фітинги", position: 5)
heating  = category("Опалення", position: 6)

products = [
  [ kitchen,  "Змішувач для кухні Grohe Eurosmart", "GR-33281", "Grohe", "Латунь", "Хром", 3899, 12, true,
   "Одноважільний змішувач з поворотним виливом і керамічним картриджем 46 мм." ],
  [ kitchen,  "Змішувач для кухні Hansgrohe Focus M41", "HG-31806", "Hansgrohe", "Латунь", "Чорний", 6250, 5, false,
   "Високий вилив, функція економії води EcoSmart, матове чорне покриття." ],
  [ bath_mix, "Змішувач для ванни Kludi Logo", "KL-376810", "Kludi", "Латунь", "Хром", 2790, 8, true,
   "Змішувач з перемикачем ванна/душ, у комплекті лійка та шланг 1,5 м." ],
  [ bath_mix, "Змішувач для умивальника Grohe BauEdge", "GR-23328", "Grohe", "Латунь", "Хром", 2450, 0, false,
   "Компактний змішувач для раковини з донним клапаном." ],
  [ sinks,    "Раковина Cersanit Moduo 60", "CS-MD60", "Cersanit", "Кераміка", "Білий", 1890, 7, true,
   "Меблева раковина шириною 60 см з отвором під змішувач." ],
  [ sinks,    "Раковина накладна Kolo Modo 50", "KO-MD50", "Kolo", "Кераміка", "Білий", 2650, 4, false,
   "Накладна раковина прямокутної форми, антибактеріальна глазур." ],
  [ toilets,  "Унітаз-компакт Cersanit Parva Clean On", "CS-PRV-CO", "Cersanit", "Кераміка", "Білий", 5490, 6, true,
   "Безободковий унітаз з сидінням soft-close, подвійний злив 3/6 л." ],
  [ toilets,  "Унітаз підвісний Roca The Gap Rimless", "RC-GAP-R", "Roca", "Кераміка", "Білий", 6990, 3, false,
   "Підвісний безободковий унітаз, кріплення приховане, сидіння в комплекті." ],
  [ tubs,     "Ванна акрилова Kolo Comfort Plus 170x75", "KO-CP170", "Kolo", "Акрил", "Білий", 7890, 2, false,
   "Прямокутна акрилова ванна з посиленим дном, ніжки в комплекті." ],
  [ tubs,     "Ванна сталева Kaldewei Saniform Plus 160", "KW-SF160", "Kaldewei", "Сталь", "Білий", 9450, 1, false,
   "Сталева емальована ванна товщиною 3,5 мм, гарантія 30 років." ],
  [ showers,  "Душова система Grohe Tempesta 210", "GR-26381", "Grohe", "Латунь", "Хром", 8990, 4, true,
   "Душова стійка з верхнім душем 210 мм, ручною лійкою і термостатом." ],
  [ showers,  "Ручна лійка Hansgrohe Crometta 100", "HG-26823", "Hansgrohe", "Пластик", "Хром", 690, 25, false,
   "Лійка з двома режимами струменя, захист від вапняного нальоту." ],
  [ pipes,    "Труба PPR Kalde 20 мм (4 м)", "KD-PPR20", "Kalde", "Поліпропілен", "Білий", 145, 120, false,
   "Поліпропіленова труба PN20 для холодної та гарячої води." ],
  [ pipes,    "Кран кульовий Valtec Base 1/2\"", "VT-BS12", "Valtec", "Латунь", "Жовтий", 210, 60, false,
   "Кульовий кран з ручкою-важелем, внутрішня різьба." ],
  [ heating,  "Радіатор сталевий Purmo Compact 22 500x1000", "PR-C22-510", "Purmo", "Сталь", "Білий", 4350, 9, true,
   "Панельний радіатор з боковим підключенням, потужність 1826 Вт." ],
  [ heating,  "Рушникосушка Laris Класик 500x800", "LR-KL58", "Laris", "Нержавіюча сталь", "Хром", 2190, 0, false,
   "Водяна рушникосушка з бічним підключенням." ]
]

created = products.map do |cat, name, sku, brand, material, color, price, stock, featured, description|
  Product.create!(category: cat, name: name, sku: sku, brand: brand, material: material, color: color,
                  price: price, stock: stock, featured: featured, description: description)
end

# Фото товарів: файли з папки db/seeds/images, назва файлу починається з артикула
# (наприклад GR-33281.jpg, GR-33281-2.jpg). Товари без фото показуються із заглушкою.
images_dir = Rails.root.join("db", "seeds", "images")
if Dir.exist?(images_dir)
  photo_files = Dir.children(images_dir).select { |f| f.match?(/\.(jpe?g|png|webp)\z/i) }.sort
  created.each do |product|
    photo_files.select { |f| f.upcase.start_with?(product.sku.upcase) }.each do |file|
      product.images.attach(io: File.open(images_dir.join(file)), filename: file)
    end
  end
end

admin = User.create!(name: "Адміністратор", email: "admin@santehdim.ua", phone: "+380671234567",
                     password: "admin12345", role: "admin")
User.create!(name: "Менеджер Олена", email: "manager@santehdim.ua", phone: "+380671234568",
             password: "manager12345", role: "manager")
buyer = User.create!(name: "Іван Петренко", email: "buyer@santehdim.ua", phone: "+380501112233",
                     password: "buyer12345", role: "customer")
User.create!(name: "Марія Коваль", email: "maria@example.com", phone: "+380631234567",
             password: "maria12345", role: "customer")
User.create!(name: "Олег Бондар", email: "oleg@example.com", phone: "+380971234567",
             password: "oleg12345", role: "customer", blocked: true)

order = Order.new(user: buyer, name: buyer.name, email: buyer.email, phone: buyer.phone,
                  delivery_method: nova_poshta, city: "Івано-Франківськ",
                  warehouse: "Відділення №5 (до 30 кг): вул. Василіянок, 48", payment_method: "При отриманні",
                  status: "Виконано", ttn: "20451234567890")
order.order_items.build(product: created[0], quantity: 1, price: created[0].price)
order.order_items.build(product: created[4], quantity: 1, price: created[4].price)
order.calculate_total
order.save!

order2 = Order.new(user: buyer, name: buyer.name, email: buyer.email, phone: buyer.phone,
                   delivery_method: pickup, status: "Нове",
                   # неоплачене онлайн-замовлення — у кабінеті покупця буде кнопка «Оплатити»
                   payment_method: PaymentGateway.provider ? Order::ONLINE_PAYMENT : "При отриманні")
order2.order_items.build(product: created[11], quantity: 2, price: created[11].price)
order2.calculate_total
order2.save!

Review.create!(product: created[0], user: buyer, rating: 5, approved: true,
               body: "Гарний змішувач, легко встановив сам. Не тече, важіль ходить плавно.")
Review.create!(product: created[4], user: buyer, rating: 4, approved: true,
               body: "Якісна кераміка, але отвір під змішувач довелося трохи розширити.")
Review.create!(product: created[11], user: buyer, rating: 5, approved: false,
               body: "Зручна лійка, тиск хороший.")

ContactMessage.create!(name: "Петро Іваненко", email: "petro@example.com", phone: "+380671112233",
                       subject: "Питання про товар", status: "Нове",
                       body: "Товар: #{created[10].name} (арт. #{created[10].sku})\n\nЧи підійде ця душова система для тиску 2 бар?")
ContactMessage.create!(user: buyer, name: buyer.name, email: buyer.email, subject: "Замовлення та доставка",
                       status: "Закрито", replied_at: 1.day.ago,
                       body: "Підкажіть, будь ласка, коли відправите замовлення №#{order2.id}?",
                       admin_reply: "Добрий день! Замовлення буде готове до самовивозу завтра після 12:00.")

puts "Створено: #{Category.count} категорій, #{Product.count} товарів, #{User.count} користувачі, " \
     "#{DeliveryMethod.count} способи доставки, #{Order.count} замовлення, #{Review.count} відгуки, #{ContactMessage.count} звернення"
puts "Товарів з фото: #{Product.joins(:images_attachments).distinct.count} з #{Product.count}"
puts "Адміністратор: #{admin.email} / admin12345"
