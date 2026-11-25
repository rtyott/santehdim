# Власний код: базовий контролер адмін-панелі, доступ лише для manager/admin (NFR-004)
module Admin
  class BaseController < ApplicationController
    before_action :require_staff

    private

    def require_staff
      return if staff?
      redirect_to login_path, alert: "Розділ доступний лише персоналу магазину"
    end

    # Дії, доступні тільки адміністратору (менеджер їх не бачить)
    def require_admin
      return if admin?
      redirect_to admin_root_path, alert: "Цей розділ доступний лише адміністратору"
    end
  end
end
