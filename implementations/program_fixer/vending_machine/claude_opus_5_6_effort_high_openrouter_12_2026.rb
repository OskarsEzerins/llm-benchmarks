class VendingMachine
  DEFAULT_PRICE = 1.25
  FLOAT_PRECISION = 10

  attr_reader :balance

  def initialize(items = nil)
    @inventory = build_inventory(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return unless positive_number?(amount)

    @balance = (@balance + amount.to_f).round(FLOAT_PRECISION)
  end

  def select_item(name)
    item = find_item(name)

    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance = (@balance - item[:price]).round(FLOAT_PRECISION)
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

    check_stock(name)
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }.map(&:dup)
  end

  private

  def build_inventory(items)
    return [] unless items.is_a?(Array)

    items.select { |item| valid_item?(item) }.map do |item|
      quantity = item[:quantity]
      quantity = 0 unless quantity.is_a?(Integer) && quantity > 0
      item.merge(price: item[:price].to_f, quantity: quantity)
    end
  end

  def find_item(name)
    return nil unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end

  def valid_item?(item)
    item.is_a?(Hash) && valid_name?(item[:name]) && valid_price?(item[:price])
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def valid_price?(price)
    real_number?(price) && price >= 0
  end

  def positive_number?(value)
    real_number?(value) && value > 0
  end

  def real_number?(value)
    value.is_a?(Numeric) && value.real? && value.to_f.finite?
  end
end