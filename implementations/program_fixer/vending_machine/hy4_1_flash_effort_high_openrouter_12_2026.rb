require 'bigdecimal'

class VendingMachine
  attr_reader :balance, :inventory

  def balance=(amount)
    return @balance unless comparable_numeric?(amount) && finite_numeric?(amount)
    return @balance if amount < 0

    value = amount.to_f
    return @balance unless value.finite?

    @balance = value
  end

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      data = symbolize_keys(item)
      name = data[:name]
      price = normalize_price(data[:price])
      quantity = normalize_non_negative_integer(data[:quantity])

      next unless valid_name?(name) && !price.nil? && !quantity.nil?

      existing = find_item(name)
      if existing
        existing[:quantity] += quantity
      else
        @inventory << { name: name, price: price, quantity: quantity }
      end
    end
  end

  def insert_money(amount)
    return nil unless positive_finite_numeric?(amount)

    amount_f = amount.to_f
    return nil unless amount_f.finite?

    new_balance = (to_decimal(@balance) + to_decimal(amount_f)).to_f
    return nil unless new_balance.finite?

    @balance = new_balance
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = find_item(name)
    return 'Item not found' unless item
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if to_decimal(@balance) < to_decimal(item[:price])

    new_balance = (to_decimal(@balance) - to_decimal(item[:price])).to_f
    @balance = new_balance.abs < 1e-10 ? 0.0 : new_balance
    item[:quantity] -= 1

    "Dispensed #{item[:name]}"
  end

  def check_stock(name)
    return 0 unless valid_name?(name)

    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return nil unless valid_name?(name)

    qty = normalize_positive_integer(quantity)
    return nil unless qty

    item = find_item(name)
    if item
      item[:quantity] += qty
    else
      item = { name: name, price: 1.25, quantity: qty }
      @inventory << item
    end

    item[:quantity]
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def find_item(name)
    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def symbolize_keys(hash)
    hash.each_with_object({}) do |(key, value), result|
      result[key.to_sym] = value if key.respond_to?(:to_sym)
    end
  end

  def normalize_price(value)
    return nil unless comparable_numeric?(value) && finite_numeric?(value)
    return nil if value < 0

    price = value.to_f
    return nil unless price.finite?

    price = 0.0 if price == 0.0
    price
  end

  def normalize_non_negative_integer(value)
    return nil unless comparable_numeric?(value) && finite_numeric?(value)
    return nil if value < 0
    return nil unless value == value.to_i

    value.to_i
  end

  def normalize_positive_integer(value)
    return nil unless comparable_numeric?(value) && finite_numeric?(value)
    return nil if value <= 0
    return nil unless value == value.to_i

    value.to_i
  end

  def positive_finite_numeric?(value)
    comparable_numeric?(value) && finite_numeric?(value) && value > 0
  end

  def comparable_numeric?(value)
    value.is_a?(Numeric) && value.respond_to?(:>) && value.respond_to?(:<)
  end

  def finite_numeric?(value)
    !value.respond_to?(:finite?) || value.finite?
  end

  def to_decimal(value)
    BigDecimal(value.to_s)
  end
end