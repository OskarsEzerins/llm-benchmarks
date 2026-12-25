require "bigdecimal"

class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = finite_float(item[:price])
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless price && price >= 0.0
      next unless quantity.is_a?(Integer) && quantity >= 0

      @inventory << { name: name.dup, price: price, quantity: quantity }
    end
  end

  def insert_money(amount)
    value = finite_float(amount)
    return unless value && value.positive?

    new_balance = (decimal(@balance) + decimal(value)).to_f
    return unless new_balance.finite?

    @balance = new_balance
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    item = find_item(name)

    return "Item not found" unless item
    return "Item out of stock" if item[:quantity].zero?
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance = (decimal(@balance) - decimal(item[:price])).to_f
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity.positive?

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name.dup, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |item| item[:quantity].positive? }.map do |item|
      { name: item[:name].dup, price: item[:price], quantity: item[:quantity] }
    end
  end

  private

  def valid_name?(name)
    name.is_a?(String) && !name.empty?
  end

  def find_item(name)
    return unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end

  def finite_float(value)
    return unless value.is_a?(Numeric) && value.real?

    number = value.to_f
    number if number.finite?
  end

  def decimal(value)
    BigDecimal(value.to_s)
  end
end