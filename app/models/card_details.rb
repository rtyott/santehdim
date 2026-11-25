# Власний код: дані платіжної картки з форми навчального платіжного шлюзу (FR-081).
# Об'єкт живе лише під час одного запиту і не зберігається в базі: в історії оплати
# лишаються тільки тип картки та останні 4 цифри (див. #masked).
class CardDetails
  include ActiveModel::Model
  include ActiveModel::Attributes

  # Тестова картка, для якої «банк» відхиляє оплату; будь-яка інша правильна картка проходить
  DECLINED_NUMBER = "4000000000000002".freeze

  attribute :card_number, :string
  attribute :expiry, :string
  attribute :cvv, :string

  validate :number_must_be_valid
  validate :expiry_must_be_valid
  validate :cvv_must_be_valid

  # Номер без пробілів і дефісів
  def digits
    card_number.to_s.gsub(/[\s-]/, "")
  end

  def brand
    case digits
    when /\A4/ then "Visa"
    when /\A(5[1-5]|2[2-7])/ then "Mastercard"
    else "Картка"
    end
  end

  def masked
    "#{brand} •••• #{digits.last(4)}"
  end

  def declined?
    digits == DECLINED_NUMBER
  end

  private

  def number_must_be_valid
    return if digits.match?(/\A\d{13,19}\z/) && luhn_valid?

    errors.add(:base, "Номер картки введено неправильно")
  end

  # Алгоритм Луна: контрольна сума, яку мають усі справжні номери карток
  def luhn_valid?
    sum = digits.reverse.chars.each_with_index.sum do |char, index|
      digit = char.to_i
      if index.odd?
        digit *= 2
        digit -= 9 if digit > 9
      end
      digit
    end
    (sum % 10).zero?
  end

  def expiry_must_be_valid
    match = expiry.to_s.strip.match(%r{\A(\d{2})\s*/\s*(\d{2})\z})
    unless match && (1..12).cover?(match[1].to_i)
      errors.add(:base, "Термін дії вкажіть у форматі ММ/РР")
      return
    end

    valid_until = Date.new(2000 + match[2].to_i, match[1].to_i, 1).end_of_month
    errors.add(:base, "Термін дії картки минув") if valid_until < Date.current
  end

  def cvv_must_be_valid
    return if cvv.to_s.match?(/\A\d{3}\z/)

    errors.add(:base, "CVV — це три цифри на звороті картки")
  end
end
