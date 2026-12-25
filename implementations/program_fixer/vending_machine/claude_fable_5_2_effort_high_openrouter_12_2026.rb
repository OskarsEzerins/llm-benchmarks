class VendingMachine
  DEFAULT_PRICE = 1.25

  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance   = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      next if name.nil? || (name.respond_to?(:empty?) && name.empty?)

      price = item[:price]
      next unless valid_number?(price) && price >= 0

      quantity = item[:quantity]
      quantity = valid_number?(quantity) && quantity > 0 ? quantity.to_i : 0

      @inventory << { name: name, price: price.to_f, quantity: quantity }
    end
  end

  def insert_money(amount)
    return unless valid_number?(amount) && amount > 0

    @balance = (@balance + amount.to_f).round(2)
  end

  def select_item(name)
    return 'Item not found' if blank_name?(name)

    item = find_item(name)

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).round(2)
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if blank_name?(name)

    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return if blank_name?(name)
    return unless quantity.is_a?(Integer) && quantity > 0

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name, price: DEFAULT_PRICE, quantity: quantity }
      quantity
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }.map(&:dup)
  end

  private

  def find_item(name)
    @inventory.find { |i| i[:name] == name }
  end

  def blank_name?(name)
    name.nil? || (name.respond_to?(:empty?) && name.empty?)
  end

  def valid_number?(value)
    return false unless value.is_a?(Numeric)
    return false unless value.real?

    float = value.to_f
    !float.nan? && !float.infinite?
  rescue StandardError
    false
  end
end