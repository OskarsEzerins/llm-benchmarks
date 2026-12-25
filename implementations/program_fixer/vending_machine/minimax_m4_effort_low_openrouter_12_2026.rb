class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless valid_inventory_item?(item)

      @inventory << {
        name: item[:name],
        price: Float(item[:price]),
        quantity: item[:quantity].to_i
      }
    end
  end

  def insert_money(amount)
    return unless valid_money?(amount)

    @balance += Float(amount)
  rescue ArgumentError, TypeError, RangeError
    nil
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return "Item not found" unless valid_name?(name)

    item = find_item(name)

    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance -= item[:price]
    item[:quantity] -= 1

    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 unless valid_name?(name)

    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return false unless valid_name?(name) && valid_quantity?(quantity)

    quantity = quantity.to_i
    item = find_item(name)

    if item
      item[:quantity] += quantity
    else
      @inventory << {
        name: name,
        price: 1.25,
        quantity: quantity
      }
    end

    true
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def find_item(name)
    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    return false if name.nil?
    return false if name.respond_to?(:empty?) && name.empty?

    name.is_a?(String) || name.is_a?(Symbol)
  end

  def valid_money?(amount)
    amount.is_a?(Numeric) &&
      amount.respond_to?(:finite?) &&
      amount.finite? &&
      amount > 0
  end

  def valid_quantity?(quantity)
    quantity.is_a?(Numeric) &&
      quantity.respond_to?(:finite?) &&
      quantity.finite? &&
      quantity > 0 &&
      quantity == quantity.to_i
  rescue ArgumentError, TypeError
    false
  end

  def valid_inventory_item?(item)
    return false unless item.is_a?(Hash)
    return false unless valid_name?(item[:name])
    return false unless valid_price?(item[:price])
    return false unless valid_inventory_quantity?(item[:quantity])

    true
  end

  def valid_price?(price)
    price.is_a?(Numeric) &&
      price.respond_to?(:finite?) &&
      price.finite? &&
      price >= 0
  end

  def valid_inventory_quantity?(quantity)
    quantity.is_a?(Numeric) &&
      quantity.respond_to?(:finite?) &&
      quantity.finite? &&
      quantity >= 0 &&
      quantity == quantity.to_i
  rescue ArgumentError, TypeError
    false
  end
end