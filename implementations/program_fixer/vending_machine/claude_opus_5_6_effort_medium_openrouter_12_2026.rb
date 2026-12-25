class VendingMachine
  DEFAULT_PRICE = 1.25

  attr_reader :balance, :inventory

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []
    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless valid_number?(price) && price >= 0

      quantity = valid_number?(quantity) && quantity > 0 ? quantity.to_i : 0
      @inventory << { name: name, price: price.to_f, quantity: quantity }
    end
  end

  def insert_money(amount)
    return @balance unless valid_number?(amount) && amount > 0

    @balance += amount.to_f
  end

  def select_item(name)
    item = find_item(name)

    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance = (@balance - item[:price]).round(2)
    item[:quantity] -= 1
    "Dispensed #{item[:name]}"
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
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity > 0

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name, price: DEFAULT_PRICE, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def find_item(name)
    return nil unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def valid_number?(value)
    return false unless value.is_a?(Numeric) && value.real?

    value.to_f.finite?
  end
end