# Власний код: модульні тести дерева категорій
require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "назва обов'язкова" do
    assert_not Category.new.valid?
  end

  test "ланцюжок батьківських категорій для хлібних крихт" do
    assert_equal [ categories(:mixers) ], categories(:kitchen).ancestors
    assert_empty categories(:mixers).ancestors
  end

  test "id категорії разом з підкатегоріями" do
    ids = categories(:mixers).self_and_descendant_ids
    assert_includes ids, categories(:mixers).id
    assert_includes ids, categories(:kitchen).id
    assert_not_includes ids, categories(:sinks).id
  end

  test "кореневі категорії впорядковані за позицією" do
    assert_equal [ categories(:mixers), categories(:sinks) ], Category.roots.to_a
  end

  test "категорію з товарами не можна видалити" do
    assert_not categories(:sinks).destroy
    assert Category.exists?(categories(:sinks).id)
  end

  test "рівень вкладеності і висота піддерева" do
    assert_equal 1, categories(:mixers).depth
    assert_equal 2, categories(:kitchen).depth
    assert_equal 2, categories(:mixers).subtree_height
  end

  test "третій рівень дозволено, четвертий — ні" do
    third = Category.create!(name: "Сенсорні", parent: categories(:kitchen))
    fourth = Category.new(name: "Занадто глибоко", parent: third)
    assert_not fourth.valid?
    assert fourth.errors[:parent].any?
  end

  test "гілку з підкатегоріями не можна перенести так, щоб вийшло більше 3 рівнів" do
    categories(:mixers).parent = categories(:sinks) # змішувачі (2 рівні) під раковини → 3 рівні — можна
    assert categories(:mixers).valid?
    sub = Category.create!(name: "Накладні", parent: categories(:sinks))
    categories(:mixers).parent = sub # 2 + 3 = 4 рівні — не можна
    assert_not categories(:mixers).valid?
  end

  test "категорію не можна вкласти саму в себе чи у свою підкатегорію" do
    mixers = categories(:mixers)
    mixers.parent = mixers
    assert_not mixers.valid?
    mixers.parent = categories(:kitchen)
    assert_not mixers.valid?
  end
end
