class VendingMachine
  DEFAULT_RESTOCK_PRICE = 1.25

  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless price.is_a?(Numeric) && quantity.is_a?(Numeric)
      next if price.negative? || quantity.negative?

      @inventory << { name: name, price: price.to_f, quantity: quantity.to_i }
    end
  end

  def insert_money(amount)
    return @balance unless amount.is_a?(Numeric)
    return @balance unless amount.finite? && amount > 0

    @balance += amount.to_f
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = find_item(name)
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance -= item[:price]
    item[:quantity] -= 1
    "Dispensed #{item[:name]}"
  end

  def check_stock(name)
    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity > 0

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name, price: DEFAULT_RESTOCK_PRICE, quantity: quantity }
    end

    check_stock(name)
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def find_item(name)
    return nil unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end
end