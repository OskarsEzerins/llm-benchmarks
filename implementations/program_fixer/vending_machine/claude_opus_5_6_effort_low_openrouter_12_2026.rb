class VendingMachine
  DEFAULT_PRICE = 1.25

  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = normalize_items(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return @balance unless valid_number?(amount) && amount > 0

    @balance = (@balance + amount.to_f).round(2)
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

    check_stock(name)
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

  def normalize_items(items)
    return [] unless items.is_a?(Array)

    items.each_with_object([]) do |item, result|
      next unless item.is_a?(Hash) && valid_name?(item[:name])
      next unless valid_number?(item[:price]) && item[:price] >= 0

      quantity = valid_number?(item[:quantity]) ? [item[:quantity].to_i, 0].max : 0
      result << { name: item[:name], price: item[:price].to_f, quantity: quantity }
    end
  end
end