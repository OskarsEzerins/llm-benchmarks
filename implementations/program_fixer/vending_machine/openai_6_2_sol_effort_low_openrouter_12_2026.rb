class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash) && valid_name?(item[:name])

      quantity = item[:quantity]
      price = numeric_float(item[:price])
      next unless quantity.is_a?(Integer) && quantity >= 0
      next unless price && price >= 0.0

      @inventory << { name: item[:name].dup, price: price, quantity: quantity }
    end
  end

  def insert_money(amount)
    value = numeric_float(amount)
    return unless value && value.positive?

    total = @balance + value
    @balance = total if total.finite?
  end

  def select_item(name)
    item = find_item(name)
    return 'Item not found' unless item
    return 'Item out of stock' if item[:quantity].zero?
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance -= item[:price]
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name) && quantity.is_a?(Integer) && quantity.positive?

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name.dup, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.filter_map do |item|
      item.merge(name: item[:name].dup) if item[:quantity].positive?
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

  def numeric_float(value)
    return unless value.is_a?(Numeric) && value.real?

    number = Float(value)
    number if number.finite?
  rescue ArgumentError, TypeError, RangeError
    nil
  end
end