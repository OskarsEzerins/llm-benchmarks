require 'bigdecimal'

class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)
      next unless valid_name?(item[:name])
      next unless valid_number?(item[:price]) && item[:price] >= 0
      next unless item[:quantity].is_a?(Integer) && item[:quantity] >= 0

      @inventory << {
        name: item[:name],
        price: item[:price].to_f,
        quantity: item[:quantity]
      }
    end
  end

  def insert_money(amount)
    return unless valid_number?(amount) && amount > 0

    new_balance = (BigDecimal(@balance.to_s) + BigDecimal(amount.to_f.to_s)).to_f
    @balance = new_balance if new_balance.finite?
  end

  def select_item(name)
    item = find_item(name)

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (BigDecimal(@balance.to_s) - BigDecimal(item[:price].to_s)).to_f
    item[:quantity] -= 1

    "Dispensed #{name}"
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
      @inventory << {
        name: name,
        price: 1.25,
        quantity: quantity
      }
    end
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }.map(&:dup)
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
    value.is_a?(Numeric) && value.real? && value.to_f.finite?
  end
end