# Власний код: модель категорії з деревом вкладеності (UI-010)
class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, -> { order(:position, :name) }, class_name: "Category",
           foreign_key: :parent_id, dependent: :destroy
  has_many :products, dependent: :restrict_with_error

  validates :name, presence: true

  scope :roots, -> { where(parent_id: nil).order(:position, :name) }

  # Ланцюжок батьківських категорій для «хлібних крихт» (UI-013)
  def ancestors
    list = []
    node = parent
    while node
      list.unshift(node)
      node = node.parent
    end
    list
  end

  # id категорії разом з усіма вкладеними, щоб показувати товари підкатегорій
  def self_and_descendant_ids
    [ id ] + children.flat_map(&:self_and_descendant_ids)
  end
end
