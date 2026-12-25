class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = normalize_inventory(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return @balance unless positive_number?(amount)

    @balance = (@balance + amount.to_f).to_f
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = find_item(name)
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).to_f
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

    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return nil unless valid_name?(name) && positive_number?(quantity)

    quantity = quantity.to_i
    return nil if quantity.zero?

    item = find_item(name)

    if item
      item[:quantity] += quantity
    else
      item = { name: name, price: 1.25, quantity: quantity }
      @inventory << item
    end

    item
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def normalize_inventory(items)
    return [] unless items.is_a?(Array)

    items.each_with_object([]) do |item, normalized|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless finite_number?(price) && finite_number?(quantity)

      price = price.to_f
      quantity = quantity.to_i
      next if price.negative? || quantity.negative?

      normalized << { name: name, price: price, quantity: quantity }
    end
  end

  def find_item(name)
    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    !name.nil? && !(name.respond_to?(:empty?) && name.empty?)
  end

  def finite_number?(value)
    value.is_a?(Numeric) && value.to_f.finite?
  rescue ArgumentError, TypeError, RangeError
    false
  end

  def positive_number?(value)
    finite_number?(value) && value.positive?
  rescue ArgumentError, NoMethodError
    false
  end
end