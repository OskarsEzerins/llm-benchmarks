class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @balance = 0.0
    @inventory = items.is_a?(Array) ? items : []
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && amount > 0

    @balance += amount.to_f
  end

  def select_item(name)
    return "Item not found" if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i[:name] == name }

    return "Item not found" if item.nil?
    return "Item out of stock" if (item[:quantity] || 0) == 0
    return "Insufficient funds. Please insert more money." if @balance < (item[:price] || 0).to_f

    @balance -= (item[:price] || 0).to_f
    item[:quantity] = (item[:quantity] || 0).to_i - 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i[:name] == name }
    return 0 if item.nil?

    (item[:quantity] || 0).to_i
  end

  def restock(name, quantity)
    return if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    return unless quantity.is_a?(Numeric) && quantity > 0

    qty = quantity.to_i
    item = @inventory.find { |i| i[:name] == name }

    if item
      item[:quantity] = (item[:quantity] || 0).to_i + qty
    else
      @inventory << { name: name, price: 1.25, quantity: qty }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] && i[:quantity] > 0 }
  end
end