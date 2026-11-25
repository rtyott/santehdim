# Власний код: модульні тести перевірки даних картки (навчальний платіжний шлюз)
require "test_helper"

class CardDetailsTest < ActiveSupport::TestCase
  def card(**attrs)
    CardDetails.new({ card_number: "4242 4242 4242 4242", expiry: "12/30", cvv: "123" }.merge(attrs))
  end

  test "правильна картка проходить перевірку" do
    assert card.valid?
    assert card(card_number: "5555-5555-5555-4444").valid?, "дефіси в номері допускаються"
  end

  test "номер перевіряється за алгоритмом Луна і довжиною" do
    assert_not card(card_number: "4242 4242 4242 4241").valid?
    assert_not card(card_number: "4242").valid?
    assert_not card(card_number: "abcd efgh ijkl mnop").valid?
  end

  test "термін дії: формат ММ/РР і не в минулому" do
    assert_not card(expiry: "13/30").valid?
    assert_not card(expiry: "1230").valid?
    assert_not card(expiry: "01/20").valid?
    assert card(expiry: Date.current.strftime("%m/%y")).valid?, "картка дійсна до кінця поточного місяця"
  end

  test "CVV — рівно три цифри" do
    assert_not card(cvv: "12").valid?
    assert_not card(cvv: "1234").valid?
    assert_not card(cvv: "abc").valid?
  end

  test "маска картки містить лише тип і останні 4 цифри" do
    assert_equal "Visa •••• 4242", card.masked
    assert_equal "Mastercard •••• 4444", card(card_number: "5555 5555 5555 4444").masked
  end

  test "тестова картка відмови" do
    assert card(card_number: "4000 0000 0000 0002").declined?
    assert_not card.declined?
  end
end
