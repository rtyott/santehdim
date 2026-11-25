# Власний код: модель категорії з деревом вкладеності (UI-010, FR-055)
class Category < ApplicationRecord
  MAX_DEPTH = 3 # меню й бічна панель показують до трьох рівнів
  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, -> { order(:position, :name) }, class_name: "Category",
           foreign_key: :parent_id, dependent: :destroy
  has_many :products, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 60 }
  validates :position, numericality: { only_integer: true }
  validate :parent_is_valid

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

  # Рівень вкладеності: 1 — коренева категорія
  def depth
    ancestors.size + 1
  end

  # Висота піддерева: 1 — категорія без підкатегорій
  def subtree_height
    1 + (children.map(&:subtree_height).max || 0)
  end

  private

  # Категорію не можна вкласти саму в себе чи у свою підкатегорію й не можна перевищити 3 рівні
  def parent_is_valid
    return unless parent

    if persisted? && self_and_descendant_ids.include?(parent_id)
      errors.add(:parent, "не може бути самою категорією або її підкатегорією")
    elsif parent.depth + subtree_height > MAX_DEPTH
      errors.add(:parent, "— допускається не більше #{MAX_DEPTH} рівнів вкладеності")
    end
  end
end
