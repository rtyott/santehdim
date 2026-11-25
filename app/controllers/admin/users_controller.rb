# Власний код: керування користувачами та ролями — тільки для адміністратора (FR-053)
module Admin
  class UsersController < BaseController
    before_action :require_admin
    before_action :set_user, only: [ :edit, :update, :destroy, :toggle_block ]
    before_action :protect_self, only: [ :destroy, :toggle_block ]

    def index
      @users = User.order(:name)
      @users = @users.where(role: params[:role]) if User::ROLES.include?(params[:role])
      if params[:q].present?
        query = "%#{User.sanitize_sql_like(params[:q].strip)}%"
        @users = @users.where("name LIKE ? OR email LIKE ? OR phone LIKE ?", query, query, query)
      end
      @orders_count = Order.where(user_id: @users.map(&:id)).group(:user_id).count
      @role_counts = User.group(:role).count
    end

    def new
      @user = User.new(role: "customer")
    end

    def create
      @user = User.new(user_params)
      if @user.save
        redirect_to admin_users_path, notice: "Користувача #{@user.name} створено"
      else
        render :new, status: 422
      end
    end

    def edit
    end

    def update
      attrs = user_params
      if @user == current_user && attrs[:role].present? && attrs[:role] != @user.role
        flash.now[:alert] = "Не можна змінити роль власного облікового запису"
        return render :edit, status: 422
      end
      if last_admin?(@user) && attrs[:role].present? && attrs[:role] != "admin"
        flash.now[:alert] = "Це останній адміністратор — його роль не можна змінити"
        return render :edit, status: 422
      end

      if @user.update(attrs)
        redirect_to admin_users_path, notice: "Дані користувача #{@user.name} оновлено"
      else
        render :edit, status: 422
      end
    end

    def toggle_block
      @user.update!(blocked: !@user.blocked)
      message = @user.blocked ? "заблоковано" : "розблоковано"
      redirect_to admin_users_path, notice: "Користувача #{@user.name} #{message}"
    end

    # Замовлення видаленого користувача зберігаються (user_id стає порожнім)
    def destroy
      @user.destroy
      redirect_to admin_users_path, notice: "Користувача #{@user.name} видалено"
    end

    private

    def set_user
      @user = User.find(params[:id])
    end

    # Адміністратор не може заблокувати або видалити сам себе
    def protect_self
      return unless @user == current_user
      redirect_to admin_users_path, alert: "Цю дію не можна виконати з власним обліковим записом"
    end

    def last_admin?(user)
      user.admin? && User.where(role: "admin").count == 1
    end

    # Порожній пароль у формі редагування означає «залишити поточний».
    # Роль приймається лише зі списку User::ROLES, а не будь-яке значення з форми
    def user_params
      permitted = params.require(:user).permit(:name, :email, :phone, :password, :password_confirmation)
      role = params.dig(:user, :role).to_s
      permitted[:role] = role if User::ROLES.include?(role)
      if permitted[:password].blank?
        permitted.delete(:password)
        permitted.delete(:password_confirmation)
      end
      permitted
    end
  end
end
