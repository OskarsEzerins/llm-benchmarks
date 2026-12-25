class VendingMachine
  attr_accessor :balance

  def initialize(items = nil)
    @inventory = items.is_a?(Array) ? items : []
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && !amount.is_a?(Complex)
    return unless amount > 0

    @balance += amount.to_f
  rescue StandardError
    nil
  end

  def select_item(name)
    return "Item not found" if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    return "Item not found" if item.nil?

    quantity = item[:quantity].to_i
    return "Item out of stock" if quantity <= 0

    price = item[:price].to_f
    return "Insufficient funds. Please insert more money." if @balance < price

    @balance = @balance.to_f - price
    item[:quantity] = quantity - 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance.to_f
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    return 0 if item.nil?

    item[:quantity].to_i
  rescue StandardError
    0
  end

  def restock(name, quantity)
    return if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    return unless quantity.is_a?(Numeric) && !quantity.is_a?(Complex)

    qty = quantity.to_i
    return if qty <= 0

    stock = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    if stock
      stock[:quantity] = stock[:quantity].to_i + qty
    else
      @inventory << { name: name, price: 1.25, quantity: qty }
    end
  rescue StandardError
    nil
  end

  def get_available_items
    @inventory.select { |i| i.is_a?(Hash) && i[:quantity].to_i > 0 }
  end
end