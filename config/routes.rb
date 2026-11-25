# Файл згенеровано `rails new`; маршрути нижче написано власноруч
Rails.application.routes.draw do
  root "home#index"

  # Перевірка, що застосунок працює (Render звертається сюди перед перемиканням на нову версію)
  get "up", to: "rails/health#show", as: :rails_health_check

  # Каталог, пошук, картка товару, відгуки
  resources :products, only: [ :index, :show ] do
    resources :reviews, only: :create
  end

  # Кошик (зберігається в сесії)
  resource :cart, only: :show, controller: "cart"
  post   "cart/add/:product_id",    to: "cart#add",         as: :add_to_cart
  patch  "cart/update/:product_id", to: "cart#update",      as: :update_cart_item
  delete "cart/remove/:product_id", to: "cart#remove",      as: :remove_from_cart
  post   "cart/promo",              to: "cart#apply_promo", as: :apply_promo

  # Оформлення замовлення
  resources :orders, only: [ :new, :create, :show ] do
    member { post :repeat }
    # Онлайн-оплата: /orders/:order_id/payment/new і повернення з LiqPay
    resource :payment, only: :new do
      match :result, via: [ :get, :post ]
    end
  end
  post "payments/liqpay/callback", to: "payments#liqpay_callback", as: :liqpay_callback
  post "payments/:id/test",        to: "payments#test_complete",   as: :test_payment

  # Обране
  get  "favorites",             to: "favorites#index",  as: :favorites
  post "favorites/:product_id", to: "favorites#toggle", as: :toggle_favorite

  # Реєстрація, вхід, особистий кабінет
  get    "signup",  to: "users#new"
  post   "signup",  to: "users#create"
  get    "login",   to: "sessions#new"
  post   "login",   to: "sessions#create"
  delete "logout",  to: "sessions#destroy"
  get    "account", to: "account#show"
  get    "account/edit",     to: "account#edit",            as: :edit_account
  patch  "account",          to: "account#update"
  get    "account/password", to: "account#edit_password",   as: :account_password
  patch  "account/password", to: "account#update_password"

  # Статичні сторінки з підвалу
  get "delivery", to: "pages#delivery"
  get "privacy",  to: "pages#privacy"

  # Підказки «Нової пошти» для форми оформлення (JSON)
  get "delivery/cities",     to: "delivery_lookups#cities",     as: :delivery_cities
  get "delivery/warehouses", to: "delivery_lookups#warehouses", as: :delivery_warehouses

  # Зворотний зв'язок
  get  "contacts", to: "contacts#new", as: :contacts
  post "contacts", to: "contacts#create"

  # Адмін-панель /admin
  namespace :admin do
    root "dashboard#index"
    resources :categories, except: :show # дерево категорій
    resources :delivery_methods, except: :show # способи доставки
    resources :messages, only: [ :index, :show, :update ] do # звернення зворотного зв'язку
      member { post :reply }
    end
    resources :products, except: :show do
      member { delete "images/:image_id", action: :remove_image, as: :remove_image }
    end
    resources :orders, only: [ :index, :show, :update ]
    resources :reviews, only: [ :index, :update, :destroy ]
    resources :users, except: :show do # лише для адміністратора
      member { patch :toggle_block }
    end
  end
end
