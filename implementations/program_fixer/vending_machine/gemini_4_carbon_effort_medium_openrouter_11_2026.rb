class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = sanitize_items(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return unless valid_positive_number?(amount)

    @balance = (@balance + amount.to_f).round(10).to_f
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = @inventory.find { |i| i[:name] == name }
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).round(10).to_f
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 unless valid_name?(name)

    item = @inventory.find { |i| i[:name] == name }
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name) && valid_positive_integer?(quantity)

    qty = quantity.to_i
    stock = @inventory.find { |i| i[:name] == name }
    if stock
      stock[:quantity] += qty
    else
      @inventory << { name: name, price: 1.25, quantity: qty }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end

  private

  def sanitize_items(items)
    return [] unless items.is_a?(Array)

    items.each_with_object([]) do |item, list|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless valid_non_negative_number?(price)
      next unless valid_non_negative_integer?(quantity)

      list << {
        name: name,
        price: price.to_f,
        quantity: quantity.to_i
      }
    end
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def valid_positive_number?(value)
    value.is_a?(Numeric) && value.real? && value.finite? && value > 0
  end

  def valid_non_negative_number?(value)
    value.is_a?(Numeric) && value.real? && value.finite? && value >= 0
  end

  def valid_positive_integer?(value)
    valid_positive_number?(value) && value == value.to_i
  end

  def valid_non_negative_integer?(value)
    valid_non_negative_number?(value) && value == value.to_i
  end
end