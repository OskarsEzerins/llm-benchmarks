class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)
      next unless valid_name?(item[:name])
      next unless item[:price].is_a?(Numeric) && item[:price].real?
      next unless item[:quantity].is_a?(Integer) && item[:quantity] >= 0

      price = item[:price].to_f
      next unless price.finite? && price >= 0

      @inventory << {
        name: item[:name],
        price: price,
        quantity: item[:quantity]
      }
    end
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && amount.real?

    value = amount.to_f
    return unless value.finite? && value.positive?
    return unless (@balance + value).finite?

    @balance += value
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    item = find_item(name)
    return "Item not found" unless item
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance -= item[:price]
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity.positive?

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      @inventory << { name: name, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }.map(&:dup)
  end

  private

  def valid_name?(name)
    name.is_a?(String) && !name.empty?
  end

  def find_item(name)
    return nil unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end
end