# Власний код: модерація відгуків (FR-043)
module Admin
  class ReviewsController < BaseController
    def index
      @reviews = Review.includes(:product, :user).order(approved: :asc, created_at: :desc)
    end

    def update
      Review.find(params[:id]).update(approved: true)
      redirect_to admin_reviews_path, notice: "Відгук опубліковано"
    end

    def destroy
      Review.find(params[:id]).destroy
      redirect_to admin_reviews_path, notice: "Відгук видалено"
    end
  end
end
