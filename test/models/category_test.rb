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
end
