# Власний код: обробка звернень персоналом — статуси і відповіді (FR-062..FR-064)
module Admin
  class MessagesController < BaseController
    before_action :set_message, only: [ :show, :update, :reply ]

    def index
      @messages = ContactMessage.includes(:user).recent
      @messages = @messages.where(status: params[:status]) if ContactMessage::STATUSES.include?(params[:status])
      @status_counts = ContactMessage.group(:status).count
    end

    def show
    end

    def update
      if @message.update(status: params.require(:contact_message)[:status])
        redirect_to admin_message_path(@message), notice: "Статус звернення №#{@message.id}: «#{@message.status}»"
      else
        redirect_to admin_message_path(@message), alert: @message.errors.full_messages.join(". ")
      end
    end

    # Відповідь зберігається, звернення закривається, клієнту йде лист
    def reply
      if @message.reply!(params.require(:contact_message)[:admin_reply])
        redirect_to admin_message_path(@message), notice: "Відповідь надіслано на #{@message.email}"
      else
        flash.now[:alert] = @message.errors.full_messages.join(". ")
        render :show, status: :unprocessable_entity
      end
    end

    private

    def set_message
      @message = ContactMessage.find(params[:id])
    end
  end
end
