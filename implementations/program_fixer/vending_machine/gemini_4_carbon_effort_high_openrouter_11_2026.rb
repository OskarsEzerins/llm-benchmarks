class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = sanitize_items(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return unless valid_number?(amount) && amount > 0

    @balance = (@balance + amount.to_f).round(10)
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = @inventory.find { |i| i[:name] == name }
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).round(10)
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 unless valid_name?(name)

    item = @inventory.find { |i| i[:name] == name }
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity > 0

    stock = @inventory.find { |i| i[:name] == name }
    if stock
      stock[:quantity] += quantity
    else
      @inventory << { name: name, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end

  private

  def sanitize_items(items)
    return [] unless items.is_a?(Array)

    items.each_with_object([]) do |item, valid_items|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless valid_number?(price) && price > 0
      next unless quantity.is_a?(Integer) && quantity >= 0

      valid_items << {
        name: name,
        price: price.to_f,
        quantity: quantity
      }
    end
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def valid_number?(value)
    value.is_a?(Numeric) && value.real? && value.finite?
  end
end